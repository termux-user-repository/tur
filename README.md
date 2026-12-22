# Termux User Repository (TUR)

Sounds like Arch User Repository aka AUR? TUR functioning mechanism is a bit different. Instead of building packages on-device that too in Android is quite hectic work for the user. 
So TUR saves resources and time since user could install pre-compiled package. 

## Subscribe to TUR
Add TUR in Termux. 
```
pkg install tur-repo
```
Once `tur-repo` is successfully installed, TUR packages can be installed with `pkg` or `apt` in same ways. 

NOTE: TUR's APT repository is consist of many components. `tur`, `tur-on-device` and `tur-continuous` are available by default. If you want to subscribe other components in TUR, please add them manually.

TUR also hosts a PyPI index and contains some prebuilt Python packages.
```
python -m pip install some_packages --extra-index-url https://termux-user-repository.github.io/pypi/
```

You can add this index to your pip config for convenience by adding the following lines to your pip config (`~/.config/pip/pip.conf`):
```
[install]
extra-index-url = https://termux-user-repository.github.io/pypi/
```

## Request
*Request to all TUR users.*

Please don't discuss/open issues about any of TUR packages in Termux official forum. TUR packages are not Termux's official packages, so any of the discussions are just waste of time for Termux maintainters. Users are free to discuss/open issues here. 

## Contribution

### Set up build environment
#### Method 1 (Conventional)
TUR uses same building scripts as what Termux does. So entire building mechanism is the same.
* Clone this repository.
* Change directory and execute `./setup-environment.sh`. It will fetch Termux package building scripts ([`termux/termux-packages`](https://github.com/termux/termux-packages)). 
* Set up the build environment by following [this official Termux guide](https://github.com/termux/termux-packages/wiki/Build-environment). 

#### Method 2 (Dev Container)
* Clone this repository.
* Create a dev container:
    * Visual Studio Code (local, Docker required): `Ctrl + Shift + P` &rarr; `>Dev Containers: Open Folder in Container...` &rarr; pick this repository
    * Github Codespaces (online): green `<> Code` button on this repository Github website &rarr; `Codespaces` &rarr; `+`

### Create and build a new package
* Create `build.sh` file under **`tur/<your-package-name>`** directory (_not in `packages/<your-package-name>`_). For more details, see the official wiki "[Creating new package](https://github.com/termux/termux-packages/wiki/Creating-new-package)". 
* Build the package with 
    ```
    TERMUX_INSTALL_DEPS=true ./build-package.sh -a <arch> <package-name>
    ```
  * `<arch>` accepts aarch64, arm, i686, x86_64. 
  * `TERMUX_NO_CLEAN=true` should be needed when building on an Android device. 
  * For more details, see the official wiki "[How to build package](https://github.com/termux/termux-packages/wiki/Building-packages)" and "[Build environment](https://github.com/termux/termux-packages/wiki/Build-environment)". 
* Patch the source when needed. One way to do so is:
  * After running `./build-package.sh` in the previous step, enter into `~/.termux-build/<package-name>/src` (using VS Code `File` &rarr; `Open Folder...` or `cd` in terminal)
  * *If git is not set up in the directory*, run
    ```
    git init .
    git commit -a -m "first commit"
    ```
  * Modify files needed to be patched and then run 
    ```
    git diff <path-to-modified-file> > <path-to-tur-repo>/tur/<package-name>/<any-name>.patch
    ```
  * Re-run `./build-package.sh` in the previous step. 

## TUR as a solution
TUR solves following issues of Termux user: 

* Less popular packages could be added too.
* Many Python/Node/Ruby packages need compilation on-device. TUR could make installation easy via distributing `.deb` file.
* Instead of hosting own APT repository, One could add their package in TUR. 
* One place for all packages which could not be part of official Termux repo for some reason.
* Old versions of packages are available in TUR. 



## Suggestions
Suggestions/ideas are always welcome.

Let's make TUR a single/trusted place for all unofficial debfile which supposed to be run in Termux. 
In order to achieve it we need your precious suggestions. Please let us know your suggestions through starting a discussion/issue.

## Components and other git repos
The components in TUR are listed below.

`tur`: The main component. It contains almost all the packages.

`tur-on-device`: This component contains some packages that cannot be cross-compiled. It uses [termux-docker](https://github.com/termux/termux-docker) to simulate a Termux-like environment. It runs under a self-hosted arm environment and Github-Action-provided x86 environment. Not every package is able to compile under it.

`tur-continuous`: This component contains some packages that costs lots of time to compile, e.g. Chromium-based applications.

`tur-hacking`: This component contains some hacking tools.

`tur-multilib` **WIP**: This component contains some packages that provide a multilib environment.

Some other components may be added to TUR. If you're interested in it, please see [TODO.md](TODO.md) for more information.

TUR also maintains some other Git repos. These Git repos are listed below.

`electron-tur-builder`: It contains some scripts to build a specific version of Electron and release the pre-built binaries to GitHub Releases. This repository provides an APT component called `tur-electron`.

`pypi-wheel-builder`: It contains some scripts to build and publish wheels to a custom PyPI index.

`pypi`: It hosts the pages of a PyPI index for Termux/Android. 

`dists`: It contains some scripts to publish APT repository, hosts the GitHub Pages, and holds `.deb` files in its Releases.

`termux-docker` (**Archived**): It is forked from [termux/termux-docker](https://github.com/termux/termux-docker). The original one contains some binaries and libraries which is targeting API 28, and the fork contains them which is targeting API 24. It has been replaced with `ndk-multilib-native-stubs`, which directs `clang` to link to an API level 24 `libc.so` stub.

`ndk-toolchain-gcc-9/10/11/12`: These repositories contain some build scripts to build a NDK toolchain with GCC rather than LLVM.

`tur-on-device` (**Archived**): It has been merged into TUR.

## Stargazers over time

<a href="https://www.star-history.com/?repos=termux-user-repository%2Ftur&type=date&logscale=&legend=top-left">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/chart?repos=termux-user-repository/tur&type=date&theme=dark&legend=top-left" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/chart?repos=termux-user-repository/tur&type=date&legend=top-left" />
   <img alt="Star History Chart" src="https://api.star-history.com/chart?repos=termux-user-repository/tur&type=date&legend=top-left" />
 </picture>
</a>

