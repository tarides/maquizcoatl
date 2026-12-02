
vm-pulse-direct.o:     file format elf64-x86-64


Disassembly of section .text:

0000000000000000 <vm_match>:
   0:	endbr64
   4:	push   %r15
   6:	mov    %rdi,%r11
   9:	mov    %rdx,%r15
   c:	mov    %esi,%edi
   e:	push   %r14
  10:	push   %r13
  12:	push   %r12
  14:	push   %rbp
  15:	push   %rbx
  16:	movslq 0x48(%rsp),%rbx
  1b:	mov    0x40(%rsp),%rdx
  20:	mov    0x50(%rsp),%r14
  25:	mov    %r8,-0x18(%rsp)
  2a:	mov    %r9d,-0xc(%rsp)
  2f:	test   %ebx,%ebx
  31:	jle    86 <vm_match+0x86>
  33:	cmp    $0x1,%ebx
  36:	je     35a <vm_match+0x35a>
  3c:	mov    %ebx,%ecx
  3e:	mov    %rdx,%rax
  41:	pcmpeqd %xmm0,%xmm0
  45:	shr    $1,%ecx
  47:	shl    $0x4,%rcx
  4b:	lea    (%rcx,%rdx,1),%rsi
  4f:	and    $0x10,%ecx
  52:	je     60 <vm_match+0x60>
  54:	lea    0x10(%rdx),%rax
  58:	movups %xmm0,(%rdx)
  5b:	cmp    %rax,%rsi
  5e:	je     70 <vm_match+0x70>
  60:	movups %xmm0,(%rax)
  63:	add    $0x20,%rax
  67:	movups %xmm0,-0x10(%rax)
  6b:	cmp    %rax,%rsi
  6e:	jne    60 <vm_match+0x60>
  70:	test   $0x1,%bl
  73:	je     86 <vm_match+0x86>
  75:	mov    %ebx,%eax
  77:	and    $0xfffffffe,%eax
  7a:	add    %eax,%eax
  7c:	cltq
  7e:	movq   $0xffffffffffffffff,(%rdx,%rax,4)
  86:	mov    0x38(%rsp),%eax
  8a:	xor    %r10d,%r10d
  8d:	xor    %esi,%esi
  8f:	xor    %r13d,%r13d
  92:	lea    0x0(%rip),%r9        # 99 <vm_match+0x99>
			95: R_X86_64_PC32	.rodata-0x4
  99:	cmp    %r13d,%edi
  9c:	jg     100 <vm_match+0x100>
  9e:	add    $0x1,%r10d
  a2:	cmp    0x60(%rsp),%r10d
  a7:	jl     e5 <vm_match+0xe5>
  a9:	mov    $0xffffffef,%eax
  ae:	pop    %rbx
  af:	pop    %rbp
  b0:	pop    %r12
  b2:	pop    %r13
  b4:	pop    %r14
  b6:	pop    %r15
  b8:	ret
  b9:	nopl   0x0(%rax)
  c0:	sub    $0x1,%esi
  c3:	mov    %esi,%ecx
  c5:	shl    $0x4,%rcx
  c9:	add    %r14,%rcx
  cc:	mov    (%rcx),%r8d
  cf:	mov    0x4(%rcx),%r13d
  d3:	mov    0x8(%rcx),%eax
  d6:	test   %r8d,%r8d
  d9:	je     99 <vm_match+0x99>
  db:	cmp    $0x1,%r8d
  df:	je     330 <vm_match+0x330>
  e5:	test   %esi,%esi
  e7:	jne    c0 <vm_match+0xc0>
  e9:	pop    %rbx
  ea:	mov    $0xffffffff,%eax
  ef:	pop    %rbp
  f0:	pop    %r12
  f2:	pop    %r13
  f4:	pop    %r14
  f6:	pop    %r15
  f8:	ret
  f9:	nopl   0x0(%rax)
 100:	mov    %r13d,%ecx
 103:	lea    (%rcx,%rcx,2),%rcx
 107:	lea    (%r11,%rcx,4),%rbp
 10b:	mov    0x0(%rbp),%ecx
 10e:	mov    0x4(%rbp),%r8d
 112:	mov    0x8(%rbp),%ebp
 115:	cmp    $0x9,%ecx
 118:	ja     9e <vm_match+0x9e>
 11a:	mov    %ecx,%r12d
 11d:	movslq (%r9,%r12,4),%r12
 121:	add    %r9,%r12
 124:	notrack jmp *%r12
 128:	nopl   0x0(%rax,%rax,1)
 130:	mov    %r8d,%r13d
 133:	jmp    99 <vm_match+0x99>
 138:	nopl   0x0(%rax,%rax,1)
 140:	cmp    %esi,0x58(%rsp)
 144:	jle    350 <vm_match+0x350>
 14a:	mov    %esi,%ecx
 14c:	shl    $0x4,%rcx
 150:	add    %r14,%rcx
 153:	movl   $0x0,(%rcx)
 159:	mov    %r8d,0x4(%rcx)
 15d:	add    $0x1,%esi
 160:	mov    %eax,0x8(%rcx)
 163:	movl   $0x0,0xc(%rcx)
 16a:	add    $0x1,%r13d
 16e:	jmp    99 <vm_match+0x99>
 173:	nopl   0x0(%rax,%rax,1)
 178:	mov    -0xc(%rsp),%r12d
 17d:	sub    %eax,%r12d
 180:	cmp    %ebp,%r12d
 183:	jl     9e <vm_match+0x9e>
 189:	mov    %r13d,-0x4(%rsp)
 18e:	mov    %ebp,-0x8(%rsp)
 192:	jmp    1b8 <vm_match+0x1b8>
 194:	nopl   0x0(%rax)
 198:	mov    -0x18(%rsp),%rbp
 19d:	lea    (%r8,%rcx,1),%r13d
 1a1:	lea    (%rax,%rcx,1),%r12d
 1a5:	movzbl (%r15,%r13,1),%r13d
 1aa:	cmp    %r13b,0x0(%rbp,%r12,1)
 1af:	jne    9e <vm_match+0x9e>
 1b5:	add    $0x1,%ecx
 1b8:	cmp    %ecx,-0x8(%rsp)
 1bc:	jg     198 <vm_match+0x198>
 1be:	mov    -0x8(%rsp),%ebp
 1c2:	mov    -0x4(%rsp),%r13d
 1c7:	add    %ebp,%eax
 1c9:	jmp    16a <vm_match+0x16a>
 1cb:	nopl   0x0(%rax,%rax,1)
 1d0:	lea    (%rdx,%rbx,8),%rsi
 1d4:	test   %ebx,%ebx
 1d6:	jle    203 <vm_match+0x203>
 1d8:	nopl   0x0(%rax,%rax,1)
 1e0:	mov    (%rdx),%edi
 1e2:	mov    0x4(%rdx),%ecx
 1e5:	test   %edi,%edi
 1e7:	jns    1f0 <vm_match+0x1f0>
 1e9:	movl   $0xffffffff,0x4(%rdx)
 1f0:	test   %ecx,%ecx
 1f2:	jns    1fa <vm_match+0x1fa>
 1f4:	movl   $0xffffffff,(%rdx)
 1fa:	add    $0x8,%rdx
 1fe:	cmp    %rsi,%rdx
 201:	jne    1e0 <vm_match+0x1e0>
 203:	sub    0x38(%rsp),%eax
 207:	jmp    ae <vm_match+0xae>
 20c:	nopl   0x0(%rax)
 210:	test   %esi,%esi
 212:	jle    16a <vm_match+0x16a>
 218:	movslq %esi,%rbp
 21b:	lea    -0x1(%rsi),%r12d
 21f:	shl    $0x4,%rbp
 223:	shl    $0x4,%r12
 227:	lea    (%r14,%rbp,1),%rcx
 22b:	lea    -0x10(%r14,%rbp,1),%rbp
 230:	sub    %r12,%rbp
 233:	jmp    245 <vm_match+0x245>
 235:	nopl   (%rax)
 238:	sub    $0x10,%rcx
 23c:	cmp    %rcx,%rbp
 23f:	je     16a <vm_match+0x16a>
 245:	cmp    %r8d,-0xc(%rcx)
 249:	jne    238 <vm_match+0x238>
 24b:	cmpl   $0x2,-0x10(%rcx)
 24f:	jne    238 <vm_match+0x238>
 251:	cmp    %eax,-0x8(%rcx)
 254:	jne    16a <vm_match+0x16a>
 25a:	add    $0x2,%r13d
 25e:	jmp    99 <vm_match+0x99>
 263:	nopl   0x0(%rax,%rax,1)
 268:	cmp    %esi,0x58(%rsp)
 26c:	jle    350 <vm_match+0x350>
 272:	mov    %esi,%ecx
 274:	shl    $0x4,%rcx
 278:	add    %r14,%rcx
 27b:	movl   $0x2,(%rcx)
 281:	jmp    159 <vm_match+0x159>
 286:	cs nopw 0x0(%rax,%rax,1)
 290:	cmp    %esi,0x58(%rsp)
 294:	jle    350 <vm_match+0x350>
 29a:	lea    -0x2(%r8,%r8,1),%ebp
 29f:	add    $0x1,%r13d
 2a3:	lea    (%rdx,%rbp,4),%r12
 2a7:	mov    %rbp,%rcx
 2aa:	mov    (%r12),%ebp
 2ae:	add    $0x1,%ecx
 2b1:	mov    %ebp,-0x8(%rsp)
 2b5:	lea    (%rdx,%rcx,4),%rbp
 2b9:	mov    0x0(%rbp),%ecx
 2bc:	mov    %ecx,-0x4(%rsp)
 2c0:	mov    %esi,%ecx
 2c2:	add    $0x1,%esi
 2c5:	shl    $0x4,%rcx
 2c9:	add    %r14,%rcx
 2cc:	mov    %r8d,0x4(%rcx)
 2d0:	mov    -0x8(%rsp),%r8d
 2d5:	movl   $0x1,(%rcx)
 2db:	mov    %r8d,0x8(%rcx)
 2df:	mov    -0x4(%rsp),%r8d
 2e4:	mov    %r8d,0xc(%rcx)
 2e8:	mov    %eax,(%r12)
 2ec:	movl   $0xffffffff,0x0(%rbp)
 2f3:	jmp    99 <vm_match+0x99>
 2f8:	nopl   0x0(%rax,%rax,1)
 300:	lea    -0x2(%r8,%r8,1),%ecx
 305:	add    $0x1,%r13d
 309:	mov    %eax,(%rdx,%rcx,4)
 30c:	jmp    99 <vm_match+0x99>
 311:	nopl   0x0(%rax)
 318:	lea    -0x1(%r8,%r8,1),%ecx
 31d:	add    $0x1,%r13d
 321:	mov    %eax,(%rdx,%rcx,4)
 324:	jmp    99 <vm_match+0x99>
 329:	nopl   0x0(%rax)
 330:	mov    0xc(%rcx),%r8d
 334:	lea    -0x2(%r13,%r13,1),%ebp
 339:	mov    %eax,(%rdx,%rbp,4)
 33c:	lea    0x1(%rbp),%eax
 33f:	mov    %r8d,(%rdx,%rax,4)
 343:	jmp    e5 <vm_match+0xe5>
 348:	nopl   0x0(%rax,%rax,1)
 350:	mov    $0xfffffff1,%eax
 355:	jmp    ae <vm_match+0xae>
 35a:	xor    %eax,%eax
 35c:	jmp    7a <vm_match+0x7a>
