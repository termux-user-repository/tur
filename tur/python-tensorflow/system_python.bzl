"""Local/system Python toolchain + @pypi compatibility layer for Termux builds."""

load(
    "@python_version_repo//:py_version.bzl",
    "HERMETIC_PYTHON_VERSION",
    "REQUIREMENTS",
    "WHEEL_NAME",
)
load(
    "@rules_python//python/local_toolchains:repos.bzl",
    "local_runtime_repo",
    "local_runtime_toolchains_repo",
)

_EXTRA_PACKAGES = [
    "nvidia_cuda_nvcc_cu12",
    "nvidia_nvshmem_cu12",
    "tensorflow",
    "tensorflow_cpu",
    "tf_nightly",
]

def normalize_pkg_name(name):
    for sep in ("[", "=", "<", ">", "!", "~", ";", " ", "@"):
        if sep in name:
            name = name.split(sep, 1)[0]
    out, prev = [], False
    for ch in name.strip().lower().elems():
        if ch in ("-", "_", "."):
            if not prev:
                out.append("_")
                prev = True
        else:
            out.append(ch)
            prev = False
    return "".join(out).strip("_")

def _find_python_bin(ctx):
    for key in ("PYTHON_BIN_PATH", "PYTHON"):
        p = ctx.os.environ.get(key, "")
        if p and ctx.path(p).exists:
            return p
    prefix = ctx.os.environ.get("PREFIX", "")
    if prefix and ctx.path(prefix + "/bin/python3").exists:
        return prefix + "/bin/python3"
    p = ctx.which("python3")
    if p:
        return str(p)
    fail("system_python: python3 not found (set PYTHON_BIN_PATH or PATH)")

def _host_python_impl(ctx):
    ctx.symlink(_find_python_bin(ctx), "python")
    ctx.file("BUILD.bazel", 'exports_files(["python"], visibility = ["//visibility:public"])\n')

_host_python_repo = repository_rule(
    implementation = _host_python_impl,
    environ = ["PATH", "PREFIX", "PYTHON", "PYTHON_BIN_PATH", "TERMUX_NUMPY_INCLUDE"],
    local = True,
)

def system_python_init_toolchains(interpreter_path = "python3"):
    local_runtime_repo(name = "local_python3", interpreter_path = interpreter_path, on_failure = "fail")
    local_runtime_toolchains_repo(name = "local_python_toolchains", runtimes = ["local_python3"])
    native.register_toolchains("@local_python_toolchains//:all")
    _host_python_repo(name = "python_" + HERMETIC_PYTHON_VERSION.replace(".", "_") + "_host")

def _pypi_pkg_impl(ctx):
    pkg, hub = ctx.attr.pkg_name, ctx.attr.hub_name
    extra = '\nalias(name = "numpy_headers", actual = "@{h}//numpy:numpy_headers")\n'.format(h = hub) if pkg == "numpy" else ""
    ctx.file("BUILD.bazel", """package(default_visibility = ["//visibility:public"])
alias(name = "pkg", actual = "@{h}//{p}")
filegroup(name = "data", srcs = [])
filegroup(name = "dist_info", srcs = [])
{extra}""".format(h = hub, p = pkg, extra = extra))

system_pypi_pkg = repository_rule(
    implementation = _pypi_pkg_impl,
    attrs = {"pkg_name": attr.string(mandatory = True), "hub_name": attr.string(default = "pypi")},
    local = True,
)

def _pypi_hub_impl(ctx):
    pkgs = {normalize_pkg_name(p): True for p in _EXTRA_PACKAGES + ctx.attr.extra_packages if p}
    if ctx.attr.requirements_lock:
        for line in ctx.read(ctx.attr.requirements_lock).splitlines():
            s = line.strip()
            if s and not s.startswith(("#", "-")) and ("==" in s or "@" in s):
                pkgs[normalize_pkg_name(s)] = True
    sorted_pkgs = sorted(pkgs.keys())

    numpy_include = ctx.os.environ.get("TERMUX_NUMPY_INCLUDE", "")
    if numpy_include and ctx.path(numpy_include).exists:
        ctx.symlink(numpy_include, "numpy/numpy_include")
    else:
        py = _find_python_bin(ctx)
        res = ctx.execute([py, "-c", "import numpy; print(numpy.get_include())"])
        if res.return_code != 0 or not res.stdout.strip():
            fail("system_pypi: failed to locate numpy headers via {}: {}".format(py, res.stderr))
        ctx.symlink(res.stdout.strip().splitlines()[-1].strip(), "numpy/numpy_include")

    ctx.file("BUILD.bazel", 'package(default_visibility = ["//visibility:public"])\n')
    for pkg in sorted_pkgs:
        if pkg == "numpy":
            ctx.file("numpy/BUILD.bazel", """load("@rules_cc//cc:defs.bzl", "cc_library")
load("@rules_python//python:defs.bzl", "py_library")
package(default_visibility = ["//visibility:public"])
py_library(name = "numpy")
alias(name = "pkg", actual = ":numpy")
cc_library(
    name = "numpy_headers",
    hdrs = glob(["numpy_include/**/*.h", "numpy_include/**/*.hpp"], allow_empty = True),
    strip_include_prefix = "numpy_include",
)
""")
        else:
            ctx.file(pkg + "/BUILD.bazel", """load("@rules_python//python:defs.bzl", "py_library")
package(default_visibility = ["//visibility:public"])
py_library(name = "{p}")
alias(name = "pkg", actual = ":{p}")
""".format(p = pkg))

    hub = ctx.name
    ctx.file("requirements.bzl", """load("@//third_party/py:system_python.bzl", "normalize_pkg_name", "system_pypi_pkg")
_PACKAGES = {pkgs}
all_requirements = {reqs}
all_whl_requirements = []
def requirement(name):
    return "@{h}//" + normalize_pkg_name(name)

def data_requirement(name):
    return "@{h}_" + normalize_pkg_name(name) + "//:data"

def dist_info_requirement(name):
    return "@{h}_" + normalize_pkg_name(name) + "//:dist_info"

def entry_point(pkg, script = None):
    return "@{h}//" + normalize_pkg_name(pkg)
def install_deps(**_kwargs):
    for p in _PACKAGES:
        if not native.existing_rule("{h}_" + p):
            system_pypi_pkg(name = "{h}_" + p, pkg_name = p, hub_name = "{h}")
""".format(
        h = hub,
        pkgs = repr(sorted_pkgs),
        reqs = repr(["@{}//{}".format(hub, p) for p in sorted_pkgs]),
    ))

_pypi_hub = repository_rule(
    implementation = _pypi_hub_impl,
    attrs = {
        "requirements_lock": attr.label(allow_single_file = True),
        "extra_packages": attr.string_list(default = []),
    },
    environ = ["PATH", "PREFIX", "PYTHON", "PYTHON_BIN_PATH", "TERMUX_NUMPY_INCLUDE"],
    local = True,
)

def system_pypi_init(name = "pypi", requirements_lock = None, extra_packages = []):
    extras = list(extra_packages) + ([WHEEL_NAME] if WHEEL_NAME else [])
    _pypi_hub(name = name, requirements_lock = requirements_lock or REQUIREMENTS, extra_packages = extras)
