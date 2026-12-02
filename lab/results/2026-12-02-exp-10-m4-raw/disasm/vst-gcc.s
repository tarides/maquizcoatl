
vm-vst-gcc.o:     file format elf64-x86-64


Disassembly of section .text:

0000000000000000 <vm_match>:
   0:	endbr64
   4:	push   %r15
   6:	mov    %rdi,%r11
   9:	mov    %esi,%r10d
   c:	push   %r14
   e:	push   %r13
  10:	push   %r12
  12:	push   %rbp
  13:	push   %rbx
  14:	mov    0x38(%rsp),%edi
  18:	mov    0x50(%rsp),%r15
  1d:	mov    %r8,-0x8(%rsp)
  22:	movslq 0x48(%rsp),%r8
  27:	mov    %rdx,-0x10(%rsp)
  2c:	mov    0x40(%rsp),%rdx
  31:	mov    %r9d,-0x1c(%rsp)
  36:	test   %r8d,%r8d
  39:	jle    98 <vm_match+0x98>
  3b:	cmp    $0x1,%r8d
  3f:	je     37b <vm_match+0x37b>
  45:	mov    %r8d,%ecx
  48:	mov    %rdx,%rax
  4b:	pcmpeqd %xmm0,%xmm0
  4f:	shr    $1,%ecx
  51:	shl    $0x4,%rcx
  55:	lea    (%rcx,%rdx,1),%rsi
  59:	and    $0x10,%ecx
  5c:	je     70 <vm_match+0x70>
  5e:	lea    0x10(%rdx),%rax
  62:	movups %xmm0,(%rdx)
  65:	cmp    %rax,%rsi
  68:	je     80 <vm_match+0x80>
  6a:	nopw   0x0(%rax,%rax,1)
  70:	movups %xmm0,(%rax)
  73:	add    $0x20,%rax
  77:	movups %xmm0,-0x10(%rax)
  7b:	cmp    %rax,%rsi
  7e:	jne    70 <vm_match+0x70>
  80:	test   $0x1,%r8b
  84:	je     98 <vm_match+0x98>
  86:	mov    %r8d,%eax
  89:	and    $0xfffffffe,%eax
  8c:	add    %eax,%eax
  8e:	cltq
  90:	movq   $0xffffffffffffffff,(%rdx,%rax,4)
  98:	mov    %edi,%eax
  9a:	xor    %ebp,%ebp
  9c:	xor    %esi,%esi
  9e:	xor    %ecx,%ecx
  a0:	mov    %edi,%ebx
  a2:	lea    -0x20(%r15),%r14
  a6:	lea    0x0(%rip),%rdi        # ad <vm_match+0xad>
			a9: R_X86_64_PC32	.rodata-0x4
  ad:	mov    %eax,%r13d
  b0:	mov    %r14,-0x28(%rsp)
  b5:	mov    %ebp,%r14d
  b8:	cmp    %r10d,%ecx
  bb:	jge    1bf <vm_match+0x1bf>
  c1:	nopl   0x0(%rax)
  c8:	movslq %ecx,%rax
  cb:	lea    (%rax,%rax,2),%rax
  cf:	lea    (%r11,%rax,4),%rax
  d3:	cmpl   $0x9,(%rax)
  d6:	ja     1bc <vm_match+0x1bc>
  dc:	mov    (%rax),%r9d
  df:	movslq (%rdi,%r9,4),%r9
  e3:	add    %rdi,%r9
  e6:	notrack jmp *%r9
  ea:	nopw   0x0(%rax,%rax,1)
  f0:	mov    %r13d,%eax
  f3:	mov    %ebx,%edi
  f5:	lea    (%rdx,%r8,8),%rsi
  f9:	test   %r8d,%r8d
  fc:	jle    125 <vm_match+0x125>
  fe:	xchg   %ax,%ax
 100:	mov    (%rdx),%r8d
 103:	mov    0x4(%rdx),%ecx
 106:	test   %r8d,%r8d
 109:	jns    112 <vm_match+0x112>
 10b:	movl   $0xffffffff,0x4(%rdx)
 112:	test   %ecx,%ecx
 114:	jns    11c <vm_match+0x11c>
 116:	movl   $0xffffffff,(%rdx)
 11c:	add    $0x8,%rdx
 120:	cmp    %rdx,%rsi
 123:	jne    100 <vm_match+0x100>
 125:	sub    %edi,%eax
 127:	pop    %rbx
 128:	pop    %rbp
 129:	pop    %r12
 12b:	pop    %r13
 12d:	pop    %r14
 12f:	pop    %r15
 131:	ret
 132:	nopw   0x0(%rax,%rax,1)
 138:	mov    0x4(%rax),%ebp
 13b:	test   %esi,%esi
 13d:	jle    1b0 <vm_match+0x1b0>
 13f:	mov    -0x28(%rsp),%r12
 144:	movslq %esi,%r9
 147:	shl    $0x4,%r9
 14b:	lea    -0x10(%r15,%r9,1),%rax
 150:	add    %r12,%r9
 153:	lea    -0x1(%rsi),%r12d
 157:	shl    $0x4,%r12
 15b:	sub    %r12,%r9
 15e:	jmp    169 <vm_match+0x169>
 160:	sub    $0x10,%rax
 164:	cmp    %rax,%r9
 167:	je     1b0 <vm_match+0x1b0>
 169:	cmpl   $0x2,(%rax)
 16c:	jne    160 <vm_match+0x160>
 16e:	cmp    0x4(%rax),%ebp
 171:	jne    160 <vm_match+0x160>
 173:	cmp    0x8(%rax),%r13d
 177:	jne    1b0 <vm_match+0x1b0>
 179:	add    $0x2,%ecx
 17c:	jmp    1b3 <vm_match+0x1b3>
 17e:	xchg   %ax,%ax
 180:	cmp    %esi,0x58(%rsp)
 184:	jle    382 <vm_match+0x382>
 18a:	mov    0x4(%rax),%r9d
 18e:	movslq %esi,%rax
 191:	shl    $0x4,%rax
 195:	add    %r15,%rax
 198:	movl   $0x2,(%rax)
 19e:	mov    %r9d,0x4(%rax)
 1a2:	add    $0x1,%esi
 1a5:	mov    %r13d,0x8(%rax)
 1a9:	movl   $0x0,0xc(%rax)
 1b0:	add    $0x1,%ecx
 1b3:	cmp    %ecx,%r10d
 1b6:	jg     c8 <vm_match+0xc8>
 1bc:	mov    %r14d,%ebp
 1bf:	add    $0x1,%ebp
 1c2:	cmp    0x60(%rsp),%ebp
 1c6:	jge    38c <vm_match+0x38c>
 1cc:	test   %esi,%esi
 1ce:	je     352 <vm_match+0x352>
 1d4:	movslq %esi,%rax
 1d7:	sub    $0x1,%rax
 1db:	shl    $0x4,%rax
 1df:	add    %r15,%rax
 1e2:	nopw   0x0(%rax,%rax,1)
 1e8:	mov    (%rax),%ecx
 1ea:	sub    $0x1,%esi
 1ed:	test   %ecx,%ecx
 1ef:	jne    330 <vm_match+0x330>
 1f5:	mov    0x4(%rax),%ecx
 1f8:	mov    0x8(%rax),%eax
 1fb:	jmp    a2 <vm_match+0xa2>
 200:	mov    0x4(%rax),%eax
 203:	add    $0x1,%ecx
 206:	add    %eax,%eax
 208:	cltq
 20a:	mov    %r13d,-0x4(%rdx,%rax,4)
 20f:	jmp    1b3 <vm_match+0x1b3>
 211:	nopl   0x0(%rax)
 218:	cmp    %esi,0x58(%rsp)
 21c:	jle    382 <vm_match+0x382>
 222:	mov    0x4(%rax),%r12d
 226:	add    $0x1,%ecx
 229:	lea    (%r12,%r12,1),%eax
 22d:	cltq
 22f:	shl    $0x2,%rax
 233:	lea    -0x8(%rdx,%rax,1),%rbp
 238:	mov    0x0(%rbp),%r9d
 23c:	mov    %r9d,-0x18(%rsp)
 241:	lea    -0x4(%rdx,%rax,1),%r9
 246:	mov    (%r9),%eax
 249:	mov    %eax,-0x14(%rsp)
 24d:	movslq %esi,%rax
 250:	add    $0x1,%esi
 253:	shl    $0x4,%rax
 257:	add    %r15,%rax
 25a:	mov    %r12d,0x4(%rax)
 25e:	mov    -0x18(%rsp),%r12d
 263:	movl   $0x1,(%rax)
 269:	mov    %r12d,0x8(%rax)
 26d:	mov    -0x14(%rsp),%r12d
 272:	mov    %r12d,0xc(%rax)
 276:	mov    %r13d,0x0(%rbp)
 27a:	movl   $0xffffffff,(%r9)
 281:	jmp    1b3 <vm_match+0x1b3>
 286:	cs nopw 0x0(%rax,%rax,1)
 290:	mov    0x4(%rax),%eax
 293:	add    $0x1,%ecx
 296:	add    %eax,%eax
 298:	cltq
 29a:	mov    %r13d,-0x8(%rdx,%rax,4)
 29f:	jmp    1b3 <vm_match+0x1b3>
 2a4:	nopl   0x0(%rax)
 2a8:	mov    0x4(%rax),%ecx
 2ab:	jmp    1b3 <vm_match+0x1b3>
 2b0:	mov    0x8(%rax),%ebp
 2b3:	movslq 0x4(%rax),%r9
 2b7:	mov    -0x1c(%rsp),%eax
 2bb:	mov    %ebp,-0x18(%rsp)
 2bf:	sub    %r13d,%eax
 2c2:	cmp    %ebp,%eax
 2c4:	jl     1bc <vm_match+0x1bc>
 2ca:	test   %ebp,%ebp
 2cc:	jle    36c <vm_match+0x36c>
 2d2:	mov    -0x8(%rsp),%rax
 2d7:	movslq %ebp,%r12
 2da:	movslq %r13d,%rbp
 2dd:	mov    %ecx,-0x14(%rsp)
 2e1:	add    %rax,%rbp
 2e4:	mov    -0x10(%rsp),%rax
 2e9:	add    %rax,%r9
 2ec:	xor    %eax,%eax
 2ee:	jmp    2f9 <vm_match+0x2f9>
 2f0:	add    $0x1,%rax
 2f4:	cmp    %r12,%rax
 2f7:	je     368 <vm_match+0x368>
 2f9:	movzbl (%r9,%rax,1),%ecx
 2fe:	cmp    %cl,0x0(%rbp,%rax,1)
 302:	je     2f0 <vm_match+0x2f0>
 304:	jmp    1bc <vm_match+0x1bc>
 309:	nopl   0x0(%rax)
 310:	cmp    %esi,0x58(%rsp)
 314:	jle    382 <vm_match+0x382>
 316:	mov    0x4(%rax),%r9d
 31a:	movslq %esi,%rax
 31d:	shl    $0x4,%rax
 321:	add    %r15,%rax
 324:	movl   $0x0,(%rax)
 32a:	jmp    19e <vm_match+0x19e>
 32f:	nop
 330:	cmp    $0x1,%ecx
 333:	jne    346 <vm_match+0x346>
 335:	mov    0x4(%rax),%ecx
 338:	mov    0x8(%rax),%rdi
 33c:	add    %ecx,%ecx
 33e:	movslq %ecx,%rcx
 341:	mov    %rdi,-0x8(%rdx,%rcx,4)
 346:	sub    $0x10,%rax
 34a:	test   %esi,%esi
 34c:	jne    1e8 <vm_match+0x1e8>
 352:	pop    %rbx
 353:	mov    $0xffffffff,%eax
 358:	pop    %rbp
 359:	pop    %r12
 35b:	pop    %r13
 35d:	pop    %r14
 35f:	pop    %r15
 361:	ret
 362:	nopw   0x0(%rax,%rax,1)
 368:	mov    -0x14(%rsp),%ecx
 36c:	mov    -0x18(%rsp),%eax
 370:	add    $0x1,%ecx
 373:	add    %eax,%r13d
 376:	jmp    1b3 <vm_match+0x1b3>
 37b:	xor    %eax,%eax
 37d:	jmp    8c <vm_match+0x8c>
 382:	mov    $0xfffffff1,%eax
 387:	jmp    127 <vm_match+0x127>
 38c:	mov    $0xffffffef,%eax
 391:	jmp    127 <vm_match+0x127>
