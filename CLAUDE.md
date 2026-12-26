# CLAUDE.md

Guidance for coding agents working in this repository. The [README](README.md) covers the apps,
the build and how to run them.

- Example apps for the LED Cube 2.0: C++20, one folder per app, built on
  [libcube](https://github.com/bjoernh/libcube). `Blackout3D` still uses the older matrixserver
  and isn't built. `CubeTestApp` and `PortalCube` are switched off in the root `CMakeLists.txt`.
- An app is a class derived from `cube::CubeApp("<name>", fps)` with a `loop()` that draws one
  frame and returns `false` to quit. `main()` only calls `cube::run(app)`.
- `<name>` must be the same in the constructor, in `manifest.toml`, as the CMake target and in
  the install path `share/cube/apps/<name>`. Otherwise `cubed` can't launch the app.
- Every parameter read with `params()` needs an entry with a default in `schema.toml`.
- Steer with the left stick **and** the D-pad: controllers without a stick only report the D-pad.
- Store data in `/var/lib/cube/apps/<name>/`.
- A new app also needs entries in the root `CMakeLists.txt`, `scripts/smoke-test.sh`,
  `scripts/deploy-direct.sh`, `debian/control`, `debian/copyright` and the README.
- Test: `scripts/smoke-test.sh`, as root in a Debian container. It proves that each app starts,
  not that it looks right.
- Release: raise `debian/changelog`, merge, push a tag with `beta` or `stable`, then publish the
  source as described in the README.
- Everything here becomes public. No private addresses, credentials or internal links.
