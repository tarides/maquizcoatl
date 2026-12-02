
vm-vst-gcc-O2.o:     file format elf64-x86-64


Disassembly of section .text:

0000000000000000 <vm_match>:
   0:	endbr64
   4:	push   %r15
   6:	mov    %rdi,%r11
   9:	mov    %r9d,%r15d
   c:	mov    %esi,%r10d
   f:	push   %r14
  11:	push   %r13
  13:	push   %r12
  15:	push   %rbp
  16:	push   %rbx
  17:	mov    0x48(%rsp),%edi
  1b:	mov    0x50(%rsp),%r9
  20:	mov    %rdx,-0x10(%rsp)
  25:	mov    0x40(%rsp),%rdx
  2a:	mov    %r8,-0x8(%rsp)
  2f:	mov    0x38(%rsp),%r8d
  34:	test   %edi,%edi
  36:	jle    70 <vm_match+0x70>
  38:	movslq %edi,%rbx
  3b:	mov    0x0(%rip),%rcx        # 42 <vm_match+0x42>
			3e: R_X86_64_PC32	.LC0-0x4
  42:	mov    %rdx,%rax
  45:	lea    (%rdx,%rbx,8),%rsi
  49:	and    $0x1,%ebx
  4c:	je     60 <vm_match+0x60>
  4e:	lea    0x8(%rdx),%rax
  52:	mov    %rcx,(%rdx)
  55:	cmp    %rsi,%rax
  58:	je     70 <vm_match+0x70>
  5a:	nopw   0x0(%rax,%rax,1)
  60:	mov    %rcx,(%rax)
  63:	add    $0x10,%rax
  67:	mov    %rcx,-0x8(%rax)
  6b:	cmp    %rsi,%rax
  6e:	jne    60 <vm_match+0x60>
  70:	mov    %r15d,-0x1c(%rsp)
  75:	xor    %ebp,%ebp
  77:	mov    %r8d,%eax
  7a:	xor    %esi,%esi
  7c:	mov    %ebp,%r13d
  7f:	xor    %ecx,%ecx
  81:	mov    %r8d,%ebp
  84:	lea    -0x20(%r9),%rbx
  88:	lea    0x0(%rip),%r8        # 8f <vm_match+0x8f>
			8b: R_X86_64_PC32	.rodata-0x4
  8f:	mov    %r13d,%r15d
  92:	mov    %eax,%r14d
  95:	mov    %rbx,-0x28(%rsp)
  9a:	cmp    %r10d,%ecx
  9d:	jge    1ad <vm_match+0x1ad>
  a3:	nopl   0x0(%rax,%rax,1)
  a8:	movslq %ecx,%rax
  ab:	lea    (%rax,%rax,2),%rax
  af:	lea    (%r11,%rax,4),%rax
  b3:	cmpl   $0x9,(%rax)
  b6:	ja     1aa <vm_match+0x1aa>
  bc:	mov    (%rax),%ebx
  be:	movslq (%r8,%rbx,4),%rbx
  c2:	add    %r8,%rbx
  c5:	notrack jmp *%rbx
  c8:	nopl   0x0(%rax,%rax,1)
  d0:	movslq %edi,%rcx
  d3:	mov    %r14d,%eax
  d6:	mov    %ebp,%r8d
  d9:	lea    (%rdx,%rcx,8),%rsi
  dd:	test   %edi,%edi
  df:	jle    10b <vm_match+0x10b>
  e1:	nopl   0x0(%rax)
  e8:	mov    (%rdx),%edi
  ea:	mov    0x4(%rdx),%ecx
  ed:	test   %edi,%edi
  ef:	jns    f8 <vm_match+0xf8>
  f1:	movl   $0xffffffff,0x4(%rdx)
  f8:	test   %ecx,%ecx
  fa:	jns    102 <vm_match+0x102>
  fc:	movl   $0xffffffff,(%rdx)
 102:	add    $0x8,%rdx
 106:	cmp    %rsi,%rdx
 109:	jne    e8 <vm_match+0xe8>
 10b:	sub    %r8d,%eax
 10e:	pop    %rbx
 10f:	pop    %rbp
 110:	pop    %r12
 112:	pop    %r13
 114:	pop    %r14
 116:	pop    %r15
 118:	ret
 119:	nopl   0x0(%rax)
 120:	mov    0x4(%rax),%r12d
 124:	test   %esi,%esi
 126:	jle    19e <vm_match+0x19e>
 128:	mov    -0x28(%rsp),%r13
 12d:	movslq %esi,%rbx
 130:	shl    $0x4,%rbx
 134:	lea    -0x10(%r9,%rbx,1),%rax
 139:	add    %r13,%rbx
 13c:	lea    -0x1(%rsi),%r13d
 140:	shl    $0x4,%r13
 144:	sub    %r13,%rbx
 147:	jmp    159 <vm_match+0x159>
 149:	nopl   0x0(%rax)
 150:	sub    $0x10,%rax
 154:	cmp    %rbx,%rax
 157:	je     19e <vm_match+0x19e>
 159:	cmpl   $0x2,(%rax)
 15c:	jne    150 <vm_match+0x150>
 15e:	cmp    0x4(%rax),%r12d
 162:	jne    150 <vm_match+0x150>
 164:	cmp    0x8(%rax),%r14d
 168:	jne    19e <vm_match+0x19e>
 16a:	add    $0x2,%ecx
 16d:	jmp    1a1 <vm_match+0x1a1>
 16f:	nop
 170:	cmp    %esi,0x58(%rsp)
 174:	jle    36b <vm_match+0x36b>
 17a:	mov    0x4(%rax),%ebx
 17d:	movslq %esi,%rax
 180:	shl    $0x4,%rax
 184:	add    %r9,%rax
 187:	movl   $0x2,(%rax)
 18d:	mov    %ebx,0x4(%rax)
 190:	add    $0x1,%esi
 193:	mov    %r14d,0x8(%rax)
 197:	movl   $0x0,0xc(%rax)
 19e:	add    $0x1,%ecx
 1a1:	cmp    %ecx,%r10d
 1a4:	jg     a8 <vm_match+0xa8>
 1aa:	mov    %r15d,%r13d
 1ad:	add    $0x1,%r13d
 1b1:	cmp    0x60(%rsp),%r13d
 1b6:	jge    375 <vm_match+0x375>
 1bc:	test   %esi,%esi
 1be:	je     342 <vm_match+0x342>
 1c4:	movslq %esi,%rax
 1c7:	sub    $0x1,%rax
 1cb:	shl    $0x4,%rax
 1cf:	add    %r9,%rax
 1d2:	nopw   0x0(%rax,%rax,1)
 1d8:	mov    (%rax),%ecx
 1da:	sub    $0x1,%esi
 1dd:	test   %ecx,%ecx
 1df:	jne    320 <vm_match+0x320>
 1e5:	mov    0x4(%rax),%ecx
 1e8:	mov    0x8(%rax),%eax
 1eb:	jmp    84 <vm_match+0x84>
 1f0:	mov    0x4(%rax),%eax
 1f3:	add    $0x1,%ecx
 1f6:	add    %eax,%eax
 1f8:	cltq
 1fa:	mov    %r14d,-0x4(%rdx,%rax,4)
 1ff:	jmp    1a1 <vm_match+0x1a1>
 201:	nopl   0x0(%rax)
 208:	cmp    %esi,0x58(%rsp)
 20c:	jle    36b <vm_match+0x36b>
 212:	mov    0x4(%rax),%r13d
 216:	add    $0x1,%ecx
 219:	lea    0x0(%r13,%r13,1),%eax
 21e:	cltq
 220:	shl    $0x2,%rax
 224:	lea    -0x8(%rdx,%rax,1),%r12
 229:	mov    (%r12),%ebx
 22d:	mov    %ebx,-0x18(%rsp)
 231:	lea    -0x4(%rdx,%rax,1),%rbx
 236:	mov    (%rbx),%eax
 238:	mov    %eax,-0x14(%rsp)
 23c:	movslq %esi,%rax
 23f:	add    $0x1,%esi
 242:	shl    $0x4,%rax
 246:	add    %r9,%rax
 249:	mov    %r13d,0x4(%rax)
 24d:	mov    -0x18(%rsp),%r13d
 252:	movl   $0x1,(%rax)
 258:	mov    %r13d,0x8(%rax)
 25c:	mov    -0x14(%rsp),%r13d
 261:	mov    %r13d,0xc(%rax)
 265:	mov    %r14d,(%r12)
 269:	movl   $0xffffffff,(%rbx)
 26f:	jmp    1a1 <vm_match+0x1a1>
 274:	nopl   0x0(%rax)
 278:	mov    0x4(%rax),%eax
 27b:	add    $0x1,%ecx
 27e:	add    %eax,%eax
 280:	cltq
 282:	mov    %r14d,-0x8(%rdx,%rax,4)
 287:	jmp    1a1 <vm_match+0x1a1>
 28c:	nopl   0x0(%rax)
 290:	mov    0x4(%rax),%ecx
 293:	jmp    1a1 <vm_match+0x1a1>
 298:	nopl   0x0(%rax,%rax,1)
 2a0:	mov    0x8(%rax),%r12d
 2a4:	movslq 0x4(%rax),%rbx
 2a8:	mov    -0x1c(%rsp),%eax
 2ac:	mov    %r12d,-0x18(%rsp)
 2b1:	sub    %r14d,%eax
 2b4:	cmp    %r12d,%eax
 2b7:	jl     1aa <vm_match+0x1aa>
 2bd:	test   %r12d,%r12d
 2c0:	jle    35c <vm_match+0x35c>
 2c6:	mov    -0x8(%rsp),%rax
 2cb:	movslq %r12d,%r13
 2ce:	movslq %r14d,%r12
 2d1:	mov    %ecx,-0x14(%rsp)
 2d5:	add    %rax,%r12
 2d8:	mov    -0x10(%rsp),%rax
 2dd:	add    %rax,%rbx
 2e0:	xor    %eax,%eax
 2e2:	jmp    2f1 <vm_match+0x2f1>
 2e4:	nopl   0x0(%rax)
 2e8:	add    $0x1,%rax
 2ec:	cmp    %rax,%r13
 2ef:	je     358 <vm_match+0x358>
 2f1:	movzbl (%rbx,%rax,1),%ecx
 2f5:	cmp    %cl,(%r12,%rax,1)
 2f9:	je     2e8 <vm_match+0x2e8>
 2fb:	jmp    1aa <vm_match+0x1aa>
 300:	cmp    %esi,0x58(%rsp)
 304:	jle    36b <vm_match+0x36b>
 306:	mov    0x4(%rax),%ebx
 309:	movslq %esi,%rax
 30c:	shl    $0x4,%rax
 310:	add    %r9,%rax
 313:	movl   $0x0,(%rax)
 319:	jmp    18d <vm_match+0x18d>
 31e:	xchg   %ax,%ax
 320:	cmp    $0x1,%ecx
 323:	jne    336 <vm_match+0x336>
 325:	mov    0x4(%rax),%ecx
 328:	mov    0x8(%rax),%r8
 32c:	add    %ecx,%ecx
 32e:	movslq %ecx,%rcx
 331:	mov    %r8,-0x8(%rdx,%rcx,4)
 336:	sub    $0x10,%rax
 33a:	test   %esi,%esi
 33c:	jne    1d8 <vm_match+0x1d8>
 342:	pop    %rbx
 343:	mov    $0xffffffff,%eax
 348:	pop    %rbp
 349:	pop    %r12
 34b:	pop    %r13
 34d:	pop    %r14
 34f:	pop    %r15
 351:	ret
 352:	nopw   0x0(%rax,%rax,1)
 358:	mov    -0x14(%rsp),%ecx
 35c:	mov    -0x18(%rsp),%eax
 360:	add    $0x1,%ecx
 363:	add    %eax,%r14d
 366:	jmp    1a1 <vm_match+0x1a1>
 36b:	mov    $0xfffffff1,%eax
 370:	jmp    10e <vm_match+0x10e>
 375:	mov    $0xffffffef,%eax
 37a:	jmp    10e <vm_match+0x10e>
