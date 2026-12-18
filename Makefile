%: %.s
	arm-none-eabi-as -mcpu=cortex-m3 -mthumb $^ -o $@.o
	arm-none-eabi-ld -T stm32.ld $@.o -o $@.elf
	arm-none-eabi-objcopy $@.elf -O binary $@.bin

clean:
	rm *.o *.elf
