.syntax unified
.cpu cortex-m3
.thumb

.section .text
.thumb_func

@ loops in r2
blinkn:
	cmp r2, #0
	beq blinkn_end
	
	push {lr}
blinkn_loop:
	ldr r0, =GPIOC_ODR
	ldr r1, [r0]
	eor r1, r1, #(1<<13)
	str r1, [r0]

	bl delay_200ms
	sub r2, #1
	cmp r2, #0
	bne blinkn_loop

	pop {pc}
blinkn_end:
res:
	bx lr

NMI:
	mov r3, #1
	b err
HardFault:
	mov r3, #2
	b err
MemManage:
	mov r3, #3
	b err
BusFault:
	mov r3, #4
	b err
UsageFault:
	mov r3, #5
err:
	mov r2, #2
	bl blinkn

	bl delay_1s

	lsl r2, r3, #1
	bl blinkn

	bl delay_1s

	b err
err2:
	mov r3, #6
	b err
