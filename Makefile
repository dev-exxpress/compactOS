all: os.img

boot.bin: boot.asm
	nasm -f bin boot.asm -o boot.bin

kernel.bin: kernel.asm
	nasm -f bin kernel.asm -o kernel.bin



os.img: boot.bin kernel.bin 
	dd if=/dev/zero of=os.img bs=512 count=300
	dd if=boot.bin       of=os.img bs=512 count=1 seek=0  conv=notrunc
	dd if=kernel.bin     of=os.img bs=512 seek=2  conv=notrunc
	

run:
	qemu-system-x86_64 -fda os.img

clean:
	rm -f *.bin os.img
