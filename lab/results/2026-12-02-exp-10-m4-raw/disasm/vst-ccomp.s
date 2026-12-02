
vm-vst-ccomp.o:     file format elf64-x86-64


Disassembly of section .text:

0000000000000000 <vm_match>:
   0:	sub    $0x68,%rsp
   4:	lea    0x70(%rsp),%rax
   9:	mov    %rax,(%rsp)
   d:	mov    %rbx,0x8(%rsp)
  12:	mov    %rbp,0x10(%rsp)
  17:	mov    %r12,0x18(%rsp)
  1c:	mov    %r13,0x20(%rsp)
  21:	mov    %r14,0x28(%rsp)
  26:	mov    %r15,0x30(%rsp)
  2b:	mov    0x28(%rax),%r10d
  2f:	mov    %r10d,0x58(%rsp)
  34:	mov    0x20(%rax),%ebp
  37:	mov    0x18(%rax),%r11
  3b:	mov    0x10(%rax),%r10d
  3f:	mov    %r10d,0x3c(%rsp)
  44:	mov    0x8(%rax),%r12
  48:	mov    (%rax),%r10d
  4b:	mov    %r10d,0x38(%rsp)
  50:	mov    %r9d,0x54(%rsp)
  55:	mov    %r8,0x40(%rsp)
  5a:	mov    %rdx,0x48(%rsp)
  5f:	mov    %esi,0x50(%rsp)
  63:	xor    %ecx,%ecx
  65:	mov    0x3c(%rsp),%eax
  69:	cmp    %eax,%ecx
  6b:	jge    9d <vm_match+0x9d>
  6d:	lea    0x0(,%ecx,2),%edx
  75:	movslq %edx,%rdx
  78:	mov    $0xffffffff,%eax
  7d:	mov    %eax,(%r12,%rdx,4)
  81:	lea    0x1(,%ecx,2),%r10d
  8a:	movslq %r10d,%r8
  8d:	mov    $0xffffffff,%r9d
  93:	mov    %r9d,(%r12,%r8,4)
  97:	lea    0x1(%ecx),%ecx
  9b:	jmp    65 <vm_match+0x65>
  9d:	xor    %r10d,%r10d
  a0:	mov    0x38(%rsp),%r9d
  a5:	xor    %r13d,%r13d
  a8:	xor    %ebx,%ebx
  aa:	xor    %ecx,%ecx
  ac:	mov    0x50(%rsp),%eax
  b0:	cmp    %eax,%r10d
  b3:	jge    350 <vm_match+0x350>
  b9:	movslq %r10d,%rax
  bc:	lea    0x0(,%rax,8),%r8
  c4:	lea    (%r8,%rax,4),%rsi
  c8:	mov    (%rdi,%rsi,1),%eax
  cb:	cmp    $0xa,%eax
  ce:	jae    350 <vm_match+0x350>
  d4:	lea    0x0(%rip),%rdx        # db <vm_match+0xdb>
			d7: R_X86_64_PC32	.rodata-0x4
  db:	mov    %eax,%eax
  dd:	movslq (%rdx,%rax,4),%rax
  e1:	add    %rax,%rdx
  e4:	jmp    *%rdx
  e6:	mov    %rsi,%rax
  e9:	mov    0x4(%rdi,%rax,1),%r15d
  ee:	mov    0x8(%rdi,%rax,1),%r14d
  f3:	mov    0x54(%rsp),%edx
  f7:	sub    %r9d,%edx
  fa:	cmp    %edx,%r14d
  fd:	jg     350 <vm_match+0x350>
 103:	xor    %eax,%eax
 105:	cmp    %r14d,%eax
 108:	jge    13c <vm_match+0x13c>
 10a:	lea    (%r9d,%eax,1),%r8d
 10f:	movslq %r8d,%rdx
 112:	mov    0x40(%rsp),%r8
 117:	movzbl (%r8,%rdx,1),%r8d
 11c:	lea    (%r15d,%eax,1),%esi
 121:	movslq %esi,%rdx
 124:	mov    0x48(%rsp),%rsi
 129:	movzbl (%rsi,%rdx,1),%edx
 12d:	cmp    %edx,%r8d
 130:	jne    350 <vm_match+0x350>
 136:	lea    0x1(%eax),%eax
 13a:	jmp    105 <vm_match+0x105>
 13c:	test   %ecx,%ecx
 13e:	jne    192 <vm_match+0x192>
 140:	lea    (%r9d,%r14d,1),%r9d
 145:	lea    0x1(%r10d),%r10d
 14a:	jmp    192 <vm_match+0x192>
 14c:	cmp    %ebp,%r13d
 14f:	jl     15b <vm_match+0x15b>
 151:	mov    $0xfffffff1,%eax
 156:	jmp    372 <vm_match+0x372>
 15b:	mov    0x4(%rdi,%rsi,1),%edx
 15f:	movslq %r13d,%rax
 162:	shl    $0x4,%rax
 166:	xor    %r8d,%r8d
 169:	mov    %r8d,(%r11,%rax,1)
 16d:	mov    %edx,0x4(%r11,%rax,1)
 172:	mov    %r9d,0x8(%r11,%rax,1)
 177:	xor    %ecx,%ecx
 179:	mov    %ecx,0xc(%r11,%rax,1)
 17e:	lea    0x1(%r13d),%r13d
 183:	lea    0x1(%r10d),%r10d
 188:	jmp    aa <vm_match+0xaa>
 18d:	mov    0x4(%rdi,%rsi,1),%r10d
 192:	test   %ecx,%ecx
 194:	jne    350 <vm_match+0x350>
 19a:	jmp    aa <vm_match+0xaa>
 19f:	mov    0x4(%rdi,%rsi,1),%r8d
 1a4:	lea    -0x2(,%r8d,2),%eax
 1ad:	movslq %eax,%rdx
 1b0:	mov    %r9d,(%r12,%rdx,4)
 1b4:	lea    0x1(%r10d),%r10d
 1b9:	jmp    aa <vm_match+0xaa>
 1be:	cmp    %ebp,%r13d
 1c1:	jl     1cd <vm_match+0x1cd>
 1c3:	mov    $0xfffffff1,%eax
 1c8:	jmp    372 <vm_match+0x372>
 1cd:	mov    0x4(%rdi,%rsi,1),%r8d
 1d2:	lea    -0x2(,%r8d,2),%eax
 1db:	movslq %eax,%r15
 1de:	mov    (%r12,%r15,4),%eax
 1e2:	lea    -0x1(,%r8d,2),%ecx
 1eb:	movslq %ecx,%rsi
 1ee:	mov    (%r12,%rsi,4),%r14d
 1f2:	movslq %r13d,%rcx
 1f5:	shl    $0x4,%rcx
 1f9:	mov    $0x1,%edx
 1fe:	mov    %edx,(%r11,%rcx,1)
 202:	mov    %r8d,0x4(%r11,%rcx,1)
 207:	mov    %eax,0x8(%r11,%rcx,1)
 20c:	mov    %r14d,0xc(%r11,%rcx,1)
 211:	lea    0x1(%r13d),%r13d
 216:	mov    %r9d,(%r12,%r15,4)
 21a:	mov    $0xffffffff,%eax
 21f:	mov    %eax,(%r12,%rsi,4)
 223:	lea    0x1(%r10d),%r10d
 228:	jmp    aa <vm_match+0xaa>
 22d:	mov    0x4(%rdi,%rsi,1),%esi
 231:	lea    -0x1(,%esi,2),%ecx
 239:	movslq %ecx,%r8
 23c:	mov    %r9d,(%r12,%r8,4)
 240:	lea    0x1(%r10d),%r10d
 245:	jmp    aa <vm_match+0xaa>
 24a:	cmp    %ebp,%r13d
 24d:	jl     259 <vm_match+0x259>
 24f:	mov    $0xfffffff1,%eax
 254:	jmp    372 <vm_match+0x372>
 259:	mov    0x4(%rdi,%rsi,1),%ecx
 25d:	movslq %r13d,%rax
 260:	shl    $0x4,%rax
 264:	mov    $0x2,%esi
 269:	mov    %esi,(%r11,%rax,1)
 26d:	mov    %ecx,0x4(%r11,%rax,1)
 272:	mov    %r9d,0x8(%r11,%rax,1)
 277:	xor    %esi,%esi
 279:	mov    %esi,0xc(%r11,%rax,1)
 27e:	lea    0x1(%r13d),%r13d
 283:	lea    0x1(%r10d),%r10d
 288:	jmp    aa <vm_match+0xaa>
 28d:	mov    0x4(%rdi,%rsi,1),%esi
 291:	xor    %ecx,%ecx
 293:	xor    %edx,%edx
 295:	mov    %r13,%rax
 298:	test   %eax,%eax
 29a:	jle    2c2 <vm_match+0x2c2>
 29c:	lea    -0x1(%eax),%eax
 2a0:	movslq %eax,%r8
 2a3:	shl    $0x4,%r8
 2a7:	mov    (%r11,%r8,1),%r14d
 2ab:	cmp    $0x2,%r14d
 2af:	jne    298 <vm_match+0x298>
 2b1:	mov    0x4(%r11,%r8,1),%r14d
 2b6:	cmp    %esi,%r14d
 2b9:	jne    298 <vm_match+0x298>
 2bb:	mov    0x8(%r11,%r8,1),%edx
 2c0:	jmp    2c6 <vm_match+0x2c6>
 2c2:	test   %ecx,%ecx
 2c4:	je     2df <vm_match+0x2df>
 2c6:	lea    0x2(%r10d),%esi
 2cb:	lea    0x1(%r10d),%eax
 2d0:	mov    %rsi,%r10
 2d3:	cmp    %r9d,%edx
 2d6:	cmovne %rax,%r10
 2da:	jmp    aa <vm_match+0xaa>
 2df:	lea    0x1(%r10d),%r10d
 2e4:	jmp    aa <vm_match+0xaa>
 2e9:	xor    %r10d,%r10d
 2ec:	mov    0x3c(%rsp),%eax
 2f0:	cmp    %eax,%r10d
 2f3:	jge    343 <vm_match+0x343>
 2f5:	lea    0x0(,%r10d,2),%r11d
 2fe:	movslq %r11d,%rdi
 301:	mov    (%r12,%rdi,4),%edx
 305:	lea    0x1(,%r10d,2),%r8d
 30e:	movslq %r8d,%rcx
 311:	mov    (%r12,%rcx,4),%esi
 315:	test   %edx,%edx
 317:	jge    323 <vm_match+0x323>
 319:	mov    $0xffffffff,%r8d
 31f:	mov    %r8d,(%r12,%rcx,4)
 323:	test   %esi,%esi
 325:	jge    33c <vm_match+0x33c>
 327:	lea    0x0(,%r10d,2),%r11d
 330:	movslq %r11d,%r11
 333:	mov    $0xffffffff,%esi
 338:	mov    %esi,(%r12,%r11,4)
 33c:	lea    0x1(%r10d),%r10d
 341:	jmp    2ec <vm_match+0x2ec>
 343:	mov    0x38(%rsp),%r10d
 348:	mov    %r9,%rax
 34b:	sub    %r10d,%eax
 34e:	jmp    372 <vm_match+0x372>
 350:	lea    0x1(%ebx),%ebx
 354:	mov    0x58(%rsp),%eax
 358:	cmp    %eax,%ebx
 35a:	jl     363 <vm_match+0x363>
 35c:	mov    $0xffffffef,%eax
 361:	jmp    372 <vm_match+0x372>
 363:	mov    $0x1,%ecx
 368:	test   %r13d,%r13d
 36b:	jne    395 <vm_match+0x395>
 36d:	mov    $0xffffffff,%eax
 372:	mov    0x8(%rsp),%rbx
 377:	mov    0x10(%rsp),%rbp
 37c:	mov    0x18(%rsp),%r12
 381:	mov    0x20(%rsp),%r13
 386:	mov    0x28(%rsp),%r14
 38b:	mov    0x30(%rsp),%r15
 390:	add    $0x68,%rsp
 394:	ret
 395:	lea    -0x1(%r13d),%r13d
 39a:	movslq %r13d,%r8
 39d:	shl    $0x4,%r8
 3a1:	mov    (%r11,%r8,1),%eax
 3a5:	test   %eax,%eax
 3a7:	je     3e5 <vm_match+0x3e5>
 3a9:	cmp    $0x1,%eax
 3ac:	jne    3dc <vm_match+0x3dc>
 3ae:	mov    0x4(%r11,%r8,1),%eax
 3b3:	mov    0x8(%r11,%r8,1),%esi
 3b8:	mov    0xc(%r11,%r8,1),%edx
 3bd:	lea    -0x2(,%eax,2),%r8d
 3c6:	movslq %r8d,%r8
 3c9:	mov    %esi,(%r12,%r8,4)
 3cd:	lea    -0x1(,%eax,2),%esi
 3d5:	movslq %esi,%rax
 3d8:	mov    %edx,(%r12,%rax,4)
 3dc:	test   %ecx,%ecx
 3de:	jne    368 <vm_match+0x368>
 3e0:	jmp    aa <vm_match+0xaa>
 3e5:	mov    0x4(%r11,%r8,1),%r10d
 3ea:	mov    0x8(%r11,%r8,1),%r9d
 3ef:	jmp    aa <vm_match+0xaa>
