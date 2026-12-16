# mutiny-docker

an alpine image with qemu in it, so you can watch mutinyos boot without
installing qemu on the host. it builds nothing. the kernel and the initramfs
are mounted in read only from `core/out` and `live/out`, so after a rebuild you
just run it again.

## run

```
./run
```

it builds the image if it is missing and puts you on the serial console.
`ctrl-a x` quits qemu.

## needs

- docker
- `core/out/vmlinuz`, so build core first
- `live/out/initramfs.cpio.gz`, so build live second

there is no kvm inside a container, so this is tcg emulation. a kernel this
small still boots in a few seconds.
