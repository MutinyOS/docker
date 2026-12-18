# mutiny-docker

An alpine image with qemu in it, so you can watch MutinyOS boot without
installing qemu on the host. That is the whole purpose. It is the convenience
path, not the product: the distribution is the kernel, the initramfs and the
repositories that build them, and this image contains none of that.

It builds nothing. There is no compiler in it, no source tree in it and no
MutinyOS file baked into it.

## How it works

The kernel and the initramfs are mounted in read only from `core/out` and
`live/out` at run time:

```
core/out/vmlinuz              ->  /mutiny/vmlinuz
live/out/initramfs.cpio.gz    ->  /mutiny/initramfs.cpio.gz
```

Two consequences, and both are the point. The image stays small, because the
largest things in MutinyOS are not in it. And rebuilding MutinyOS does not mean
rebuilding the docker image: run `./build all` in `core`, `./make` in `live`,
then run this again and it picks up the new artifacts. The image only ever has
to be built once.

## Run it

```
./run
```

That builds the image if it is missing, then puts you on the serial console
with the kernel booting in the terminal. There is no vnc window and no display
server involved. Quit with `ctrl-a x`, which is qemu's escape for quit, and the
container exits with it.

## What it needs

| need                          | if it is missing                     |
| ----------------------------- | ------------------------------------ |
| docker                        | install it, nothing here works without it |
| `core/out/vmlinuz`            | build `core` first: `cd ../core && ./build all` |
| `live/out/initramfs.cpio.gz`  | build `live` second: `cd ../live && ./make` |

The order matters only because `live/make` copies the busybox and dash binaries
out of `core/out`, so `core` has to have run first. Both checks are in `run`,
which stops with a one line message before it touches docker.

## The files

| file         | what it does                                                                                   |
| ------------ | ---------------------------------------------------------------------------------------------- |
| `Dockerfile` | `alpine:3.21` plus `qemu-system-x86_64`, nothing else. Copies in `entrypoint` and sets it as the entrypoint. |
| `entrypoint` | Checks that both mounted artifacts exist, prints a one line error naming the full path if one does not, then `exec`s qemu. |
| `run`        | Checks the two artifacts on the host, builds the image if it is missing, mounts both artifacts read only, runs with `-it --rm`. |

`entrypoint` is a check and then four flags:

```
qemu-system-x86_64 -kernel /mutiny/vmlinuz -initrd /mutiny/initramfs.cpio.gz \
	-append "console=ttyS0 quiet" -m 512M -nographic
```

`console=ttyS0` with `-nographic` is what puts the boot on stdout instead of a
window. `-m 512M` is the same memory `live/run` uses, so the two paths boot the
same way. `run` uses `-it` so the terminal is a real tty and the `ctrl-a x`
escape reaches qemu, and `--rm` so the container does not pile up.

If you want to point the entrypoint somewhere other than `/mutiny`, set
`MUTINY_DIR` and mount the artifacts there instead. `run` always mounts at
`/mutiny`, so this only matters when running the image by hand.

There is no `docker-compose.yml`. One image, one command.

## No kvm in a container

There is no `/dev/kvm` inside a container, so qemu runs under tcg emulation
here. `live/run` on the host passes `-enable-kvm` when `/dev/kvm` is readable;
`entrypoint` deliberately does not, because the flag would fail.

A kernel this small still boots in a few seconds. Measured on the build host
with the image and the real artifacts, the guest prints its `mutinyos 0.1`
banner about two seconds after the container starts.

## Current state

This is the part worth reading before trusting it.

- The image builds. Alpine 3.21 plus `qemu-system-x86_64` is about 85 MB on
  disk, with `apk` reporting 80 MiB across 62 packages.
- The `entrypoint` checks work. With no artifacts mounted it prints
  `no initramfs at /mutiny/initramfs.cpio.gz, mount live/out there` and exits 1.
  With dummy artifacts mounted it gets past the checks and qemu reports
  `could not load kernel`, which is the correct failure for a zero byte file.
- The real kernel boots inside it. `core/out/vmlinuz` and
  `live/out/initramfs.cpio.gz` mounted into the image reach a `#` prompt, and
  `cat /etc/os-release` inside the guest prints `PRETTY_NAME="MutinyOS 0.1"`
  with `uname -a` reporting Linux 7.3.9.
- `ctrl-a x` quits. It terminates qemu and the container exits 0.
- All of the above was done with rootless podman 6.2.1, not with docker.

The docker daemon is not reachable on the build host, so `docker build` and
`docker run` have never executed. `run` calls both by name, so `run` itself is
untested end to end. Its guard lines and its mount arguments were read, and the
same mount arguments were used by hand with podman, but the script as a whole
has not run. If you have a working docker daemon, that is the one thing left to
try.

## License

GPL v2, the same as the rest of MutinyOS. The `LICENSE` file is not in this
repository; see `core` or `repo`.
