# LED Cube example apps

Games and visualizers for the LED Cube 2.0, written in C++20 with
[libcube](https://github.com/bjoernh/libcube). They ship together as the Debian package
`cube-example-apps`. Without a cube, each app opens a simulator window instead.

## Apps

| App | What it does | Input |
|---|---|---|
| `breakout3d` | Breakout around the cube, with computer opponents | gamepads |
| `snake` | Snake around the cube, several players, computer opponents | gamepads |
| `genetic` | Colours that evolve with a genetic algorithm | – |
| `matrixrain` | Matrix-style rain that reacts to sound | microphone, gamepad |
| `picture` | Shows a PNG, also as an animation | gamepad |
| `pixelflow`, `pixelflow2` | Particles that flow with gravity | motion sensor |
| `pixelflow3` | Particle flow | gamepad |
| `rainbow` | Coloured particles that follow the cube's orientation | motion sensor, gamepad |
| `imutest` | Shows the measured direction of gravity | motion sensor |

Not part of the build:

- `CubeTestApp` and `PortalCube` use libcube, but are switched off in `CMakeLists.txt`.
- `Blackout3D` is an empty app for the older matrixserver and hasn't been ported.

### Picture

`picture` loads `~/pictures/autoload.png`, or the file given as the last argument. The image
must be 384 pixels wide: six 64×64 faces side by side, in the order top, left, front, right,
back, bottom. Further rows of 64 pixels are animation frames. `-s <n>` shows each frame for
`n` ticks at 40 per second; with `-s 0`, button A steps through them.

```bash
picture -s 4 animation.png
```

## Build

You need a C++20 compiler, CMake 3.20 or newer, Ninja, pkg-config, SDL2, Imlib2 and libcube.

On Debian 13 (trixie), arm64, or on a cube, libcube is available as a package:

```bash
sudo apt-get update && sudo apt-get install -y curl gpg ca-certificates
sudo install -d -m 755 /etc/apt/keyrings
curl -fsSL https://apt.64b.de/matrixserver.gpg | sudo gpg --dearmor -o /etc/apt/keyrings/apt-64b.gpg
echo "deb [signed-by=/etc/apt/keyrings/apt-64b.gpg] https://apt.64b.de stable main" | sudo tee /etc/apt/sources.list.d/led-cube.list
sudo apt-get update
sudo apt-get install -y git build-essential debhelper cmake ninja-build pkg-config ccache \
  libimlib2-dev libsdl2-dev libcube-dev

git clone https://github.com/bjoernh/cube-example-apps.git
cd cube-example-apps
cmake -S . -B build -G Ninja
cmake --build build
```

On other systems, build and install [libcube](https://github.com/bjoernh/libcube) first. If it
isn't in a standard location, set `PKG_CONFIG_PATH` to its `pkgconfig` folder.

### Debian package

```bash
dpkg-buildpackage -b -us -uc      # → ../cube-example-apps_<version>_arm64.deb
```

To build a published version, check out its tag first, for example `v2.1.2-beta1`.

## Run

Start an app from its own folder, so that it finds its parameters in `schema.toml`:

```bash
cd Snake
../build/Snake/snake
```

Without a cube, libcube opens its simulator. How to draw on a cube over the network is
described in the [libcube README](https://github.com/bjoernh/libcube).

On a cube, apps are started by the system service `cubed`:

```bash
cubectl launch snake
```

## Structure

Each app has its own folder:

| File | Purpose |
|---|---|
| `manifest.toml` | Name and category for the launcher |
| `schema.toml` | Parameters that can be changed while the app runs |
| `CMakeLists.txt` | Build file; also works for the app alone |
| `*.cpp`, `*.h` | The app: a class derived from `cube::CubeApp` with a `loop()` method |

## Maintainer scripts

- `scripts/smoke-test.sh` builds libcube and all apps and runs each one for a few seconds. It
  installs packages, so run it as root in a throwaway Debian container. Set
  `LIBCUBE_URL=https://github.com/bjoernh/libcube.git`.
- `scripts/build-deb.sh` builds the package in Docker and can install it on a cube. It needs
  the `cube-toolchain` repository, which isn't public; `dpkg-buildpackage` does the same.
- `scripts/deploy-direct.sh` builds a single app and copies it to a cube.

## Source

The public source is <https://github.com/bjoernh/cube-example-apps>. It contains one commit
per published version, starting with 2.1.2~beta1; development happens on a private server.
The app code of 2.1.0 and 2.1.1 is the same as in 2.1.2.

For maintainers: after each release, publish its source with
`scripts/publish-source.sh <tag> --push` (not part of the public repository).

The apps are based on
[squarewavedot/exampleApplications](https://github.com/squarewavedot/exampleApplications).
The earlier versions for the matrixserver are in
[bjoernh/LED_Cube-Example_Applications](https://github.com/bjoernh/LED_Cube-Example_Applications).

## License

GPL-3.0, see [LICENSE](LICENSE). This follows the licence of
[matrixserver](https://github.com/squarewavedot/matrixserver/blob/master/LICENSE), for which
the apps were first written.

| Author | Apps |
|---|---|
| zzaurak | first versions of Blackout3D, Breakout3D, CubeTestApp, Genetic, ImuTest, Picture, PixelFlow, PixelFlow2, PixelFlow3, Snake |
| Hannes | first version of Rainbow |
| Eve | first version of PortalCube |
| Björn Hauffe | MatrixRain, the libcube port and further development of all apps |
