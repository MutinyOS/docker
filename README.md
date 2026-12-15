mutiny-docker is a small alpine image with qemu in it, so you can watch
mutinyos boot without installing qemu on the host. it is the convenience path,
not the product, and it builds nothing. the kernel and the initramfs are
mounted in read only from core/out and live/out, so after a rebuild you just
run it again. ./run builds the image if it is missing and puts you on the
serial console, ctrl-a x quits qemu. it needs docker and the two artifacts, so
build core and then live first.
