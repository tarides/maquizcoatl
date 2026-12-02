/* Experiment #10, P0: the fixed VM, pilot slice (plans/10-generated-code.md,
   P0 and P2; vm/DESIGN.md).  One match_at call at start position `start`
   (upstream/src/regexec.c:3068) on the slice's opcodes STR, PUSH, JUMP,
   FAIL and END, with switch dispatch and a caller-provided backtrack
   stack.  Written in the intersection of the subsets VST and RefinedC
   accept: one call or memory access per expression, no && or ||, no
   goto, declarations at the top.  Frozen before P2 (sha256 in
   effort.tsv); the pilots prove this file. */
#include "vm.h"

//@rc::inlined_prelude
//@Global Instance simpl_pop_len {A} (l x : list A) (n : nat) :
//@  SimplAndUnsafe ((length l - n)%nat = length x) (x = take (length l - n) l).
//@Proof. constructor. intros ->. rewrite ?length_take ?take_length. lia. Qed.
//@
//@Global Instance simpl_push_len {A} (l x : list A) :
//@  SimplAndUnsafe ((length l + 1)%nat = length x) (∃ e, x = l ++ [e]).
//@Proof. constructor. intros [e ->]. rewrite length_app /=. lia. Qed.
//@
//@Local Transparent list_subequiv.
//@Lemma subequiv_push {A B} (f : A → B) (l : list A) (y u : B) n :
//@  list_subequiv [length l] ((f <$> l) ++ replicate (S n) u) ((f <$> l) ++ y :: replicate n u).
//@Proof.
//@  unfold list_subequiv. intros i. split.
//@  { rewrite !length_app /= !length_replicate. lia. }
//@  intros Hi. assert (i ≠ length l) as Hne by (intros ->; apply Hi; set_solver).
//@  destruct (decide (i < length l)%nat) as [Hlt|Hge].
//@  - rewrite (lookup_app_l (f <$> l)); [|rewrite length_fmap; lia].
//@    rewrite (lookup_app_l (f <$> l)); [|rewrite length_fmap; lia]. reflexivity.
//@  - rewrite (lookup_app_r (f <$> l)); [|rewrite length_fmap; lia].
//@    rewrite (lookup_app_r (f <$> l)); [|rewrite length_fmap; lia].
//@    rewrite length_fmap. destruct (i - length l)%nat as [|k] eqn:E; [lia|]. reflexivity.
//@Qed.
//@
//@Lemma subequiv_pop {A B} (f : A → B) (l : list A) (u : B) n1 n2 k :
//@  k = (length l - 1)%nat → l ≠ [] → n2 = S n1 →
//@  list_subequiv [k] ((f <$> l) ++ replicate n1 u) ((f <$> take (length l - 1) l) ++ replicate n2 u).
//@Proof.
//@  intros -> Hne ->. destruct (exists_last Hne) as (l' & x & ->).
//@  rewrite length_app /= Nat.add_sub take_app_length fmap_app -app_assoc /=.
//@  symmetry. apply subequiv_push.
//@Qed.
//@Global Opaque list_subequiv.
//@
//@Global Instance simpl_push_sub1 {A B} (f : A → B) (l : list A) e u n1 c :
//@  SimplAndUnsafe (list_subequiv [length l] ((f <$> l) ++ replicate n1 u)
//@                    ((f <$> (l ++ [e])) ++ replicate (c - length (l ++ [e])) u))
//@                 (n1 = S (c - S (length l))) | 10.
//@Proof.
//@  constructor. intros ->. rewrite fmap_app length_app /= -app_assoc /=.
//@  replace (c - (length l + 1))%nat with (c - S (length l))%nat by lia. apply subequiv_push.
//@Qed.
//@
//@Global Instance simpl_push_sub2 {A B} (f : A → B) (l : list A) e u n1 c :
//@  SimplAndUnsafe (list_subequiv [length l] ((f <$> l) ++ replicate n1 u)
//@                    ((f <$> (l ++ [e])) ++ replicate (c - (length l + 1)) u))
//@                 (n1 = S (c - S (length l))) | 10.
//@Proof.
//@  constructor. intros ->. rewrite fmap_app -app_assoc /=.
//@  replace (c - (length l + 1))%nat with (c - S (length l))%nat by lia. apply subequiv_push.
//@Qed.
//@
//@Global Instance simpl_push_sub3 {A B} (f : A → B) (l : list A) y u n1 n2 :
//@  SimplAndUnsafe (list_subequiv [length l] ((f <$> l) ++ replicate n1 u) ((f <$> l) ++ y :: replicate n2 u))
//@                 (n1 = S n2) | 10.
//@Proof. constructor. intros ->. apply subequiv_push. Qed.
//@
//@Global Instance simpl_push_sub4 {A B} (f : A → B) (l : list A) y u n1 n2 :
//@  SimplAndUnsafe (list_subequiv [length l] ((f <$> l) ++ replicate n1 u) (((f <$> l) ++ [y]) ++ replicate n2 u))
//@                 (n1 = S n2) | 10.
//@Proof. constructor. intros ->. rewrite -app_assoc /=. apply subequiv_push. Qed.
//@
//@Global Instance simpl_push_sub5 {A B} (f : A → B) (l : list A) y u n1 n2 :
//@  SimplAndUnsafe (list_subequiv [length l] ((f <$> l) ++ replicate n1 u) ((f <$> l) ++ [y] ++ replicate n2 u))
//@                 (n1 = S n2) | 10.
//@Proof. constructor. intros ->. apply subequiv_push. Qed.
//@
//@Global Instance simpl_push_sub6 {A B} (f : A → B) (l : list A) e u n1 n2 :
//@  SimplAndUnsafe (list_subequiv [length l] ((f <$> l) ++ replicate n1 u) ((f <$> (l ++ [e])) ++ replicate n2 u))
//@                 (n1 = S n2) | 20.
//@Proof. constructor. intros ->. rewrite fmap_app -app_assoc /=. apply subequiv_push. Qed.
//@
//@Global Instance simpl_fmap_replicate_nil {A B} (f : A → B) (x : list A) (n : nat) (u : B) :
//@  SimplAndUnsafe ((f <$> x) = replicate n u) (x = [] ∧ n = 0%nat) | 50.
//@Proof. constructor. intros [-> ->]. reflexivity. Qed.
//@
//@Lemma lookup_nth_error {A} (l : list A) n : l !! n = nth_error l n.
//@Proof. revert n; induction l as [|x l IH]; intros [|n]; simpl; auto. Qed.
//@Lemma max_i32 : int_type.max_int i32 = 2147483647. Proof. reflexivity. Qed.
//@Lemma min_i32 : int_type.min_int i32 = -2147483648. Proof. reflexivity. Qed.
//@Lemma max_u8 : int_type.max_int u8 = 255. Proof. reflexivity. Qed.
//@Lemma min_u8 : int_type.min_int u8 = 0. Proof. reflexivity. Qed.
//@
//@Ltac vlia := try (unfold operation in * ); lia.
//@
//@Ltac vm_prep :=
//@  repeat match goal with H : ?l !! ?n = Some _ |- _ => rewrite lookup_nth_error in H end;
//@  pose proof max_i32; pose proof min_i32; pose proof max_u8; pose proof min_u8; pose proof max_int_val;
//@  repeat match goal with
//@  | H : (?a ?= ?b)%Z = Datatypes.Lt |- _ => change (Z.lt a b) in H
//@  | H : (?a ?= ?b)%Z ≠ Datatypes.Lt |- _ => change (Z.ge a b) in H
//@  end.
//@
//@Ltac vm_facts :=
//@  repeat match goal with
//@  | Hd : decode _ ?code = Some ?cs, Hs : Forall slice_instr ?cs, H : nth_error ?code _ = Some (_, _, _) |- _ =>
//@      pose proof (op_facts _ _ _ _ _ _ _ Hd Hs H); clear H
//@  | Hf : Forall (entry_ok _ _) ?l, H : nth_error ?l _ = Some (_, _) |- _ =>
//@      pose proof (entry_facts _ _ _ _ _ _ Hf H); clear H
//@  end.
//@
//@Ltac vm_neq := first [vlia | set_solver].
//@
//@Ltac vm_fail_step :=
//@  first
//@  [ solve [eapply case_out; [eassumption|vlia]]
//@  | solve [eapply case_fail_op; [eassumption|eassumption|eassumption|vm_neq..]]
//@  | solve [eapply case_str_short; eauto; vlia]
//@  | solve [eapply g_str_diff; eauto; vlia] ].
//@
//@Ltac vm_nil := first [reflexivity | match goal with |- ?l = [] => destruct l; [reflexivity | exfalso; simpl length in *; vlia] end].
//@
//@Ltac vm_solve :=
//@  vm_prep;
//@  first
//@  [ solve [apply reach_init']
//@  | solve [vm_facts; vlia]
//@  | solve [eapply g_str_ok; eauto; vlia]
//@  | solve [eapply g_push; eauto; vlia]
//@  | solve [eapply g_jump; eauto]
//@  | solve [eapply g_pop; [eassumption|vm_fail_step|eassumption|vm_facts; vlia|vm_facts; vlia]]
//@  | solve [eapply fail_retry; [eassumption|vm_fail_step|vlia]]
//@  | solve [eapply g_nomatch; [vm_nil|eassumption|vm_fail_step]]
//@  | solve [eapply g_end; eauto; vlia]
//@  | solve [eapply g_push_full; [eassumption|eassumption|eassumption|eassumption|vlia|vlia|vlia]]
//@  | solve [eapply g_nth_step; eauto; vlia]
//@  | solve [apply Forall_take; assumption]
//@  | solve [apply Forall_app; split; [assumption | constructor; [unfold entry_ok; simpl; vm_facts; vlia | constructor]]]
//@  | solve [eapply subequiv_pop; [vlia | intros ?; subst; simpl length in *; vlia | vlia]] ].
//@rc::end

[[rc::parameters("code : {list (Z * Z * Z)}", "cs : {list instr}", "pool : {list Z}",
                 "subj : {list Z}", "start : Z", "nregs : Z", "cap : Z", "lim : Z",
                 "pcode : loc", "pstrs : loc", "psubj : loc", "pregs : loc", "pstk : loc")]]
[[rc::args("pcode @ &shr<array<struct_vm_op, {code `at_type` vm_op}>>",
           "{Z.of_nat (length code)} @ int<i32>",
           "pstrs @ &shr<array<u8, {pool `at_type` int u8}>>", "{Z.of_nat (length pool)} @ int<i32>",
           "psubj @ &shr<array<u8, {subj `at_type` int u8}>>", "{Z.of_nat (length subj)} @ int<i32>",
           "start @ int<i32>", "pregs @ &own<place<pregs>>", "nregs @ int<i32>",
           "pstk @ &own<array<struct_vm_entry, {replicate (Z.to_nat cap) (uninit struct_vm_entry)}>>",
           "cap @ int<i32>", "lim @ int<i32>")]]
[[rc::requires("{decode pool code = Some cs}", "{Forall slice_instr cs}",
               "{bytes_ok pool}", "{bytes_ok subj}",
               "{0 ≤ start ≤ Z.of_nat (length subj)}", "{0 ≤ cap}", "{1 ≤ lim}",
               "{Z.of_nat (length code) ≤ max_int}", "{Z.of_nat (length pool) ≤ max_int}",
               "{Z.of_nat (length subj) ≤ max_int}", "{lim ≤ max_int}")]]
[[rc::exists("r : Z", "lr : {list (Z * Z)}")]]
[[rc::returns("r @ int<i32>")]]
[[rc::ensures("{vm_post cs (Z.to_nat nregs) (nat_of subj) (Z.to_nat start) (Z.to_nat lim) (Z.to_nat cap) r (region (Z.to_nat nregs) [])}")]]
[[rc::ensures("own pstk : array<struct_vm_entry, {(lr `at_type` vm_entry) ++ replicate (Z.to_nat cap - length lr) (uninit struct_vm_entry)}>")]]
[[rc::tactics("all: try vm_solve.")]]
int vm_match(struct vm_op *code, int ncode, unsigned char *strs, int nstrs,
             unsigned char *subject, int len, int start,
             int *regs, int nregs,
             struct vm_entry *stack, int stack_cap, int retry_limit)
{
  int pc;
  int pos;
  int sp;
  int retries;
  int failed;
  int op;
  int a;
  int b;
  int i;
  int c1;
  int c2;
  pc = 0;
  pos = start;
  sp = 0;
  retries = 0;
  [[rc::exists("vpc : Z", "vpos : Z", "l : {list (Z * Z)}", "rt : Z")]]
  [[rc::inv_vars("pc : vpc @ int<i32>", "pos : vpos @ int<i32>",
                 "sp : {Z.of_nat (length l)} @ int<i32>", "retries : rt @ int<i32>",
                 "stack : pstk @ &own<array<struct_vm_entry, {(l `at_type` vm_entry) ++ replicate (Z.to_nat cap - length l) (uninit struct_vm_entry)}>>")]]
  [[rc::constraints("{Reach cs (nat_of subj) (Z.to_nat start) (St_of vpc vpos l) rt}",
                    "{0 ≤ rt < lim}", "{0 ≤ vpc ≤ max_int}", "{start ≤ vpos ≤ Z.of_nat (length subj)}",
                    "{(length l ≤ Z.to_nat cap)%nat}", "{Forall (entry_ok start (Z.of_nat (length subj))) l}")]]
  while (1) {
    failed = 0;
    if (pc < ncode) {
      op = code[pc].opcode;
      switch (op) {
      case 0:                       /* STR: bytes [a, a+b) of the pool */
        a = code[pc].a;
        b = code[pc].b;
        if (b > len - pos) {
          failed = 1;
        } else {
          i = 0;
          [[rc::exists("vpc : Z", "vpos : Z", "l : {list (Z * Z)}", "rt : Z", "va : Z", "vb : Z", "vi : Z")]]
          [[rc::inv_vars("pc : vpc @ int<i32>", "pos : vpos @ int<i32>",
                         "sp : {Z.of_nat (length l)} @ int<i32>", "retries : rt @ int<i32>",
                         "a : va @ int<i32>", "b : vb @ int<i32>",
                         "i : vi @ int<i32>", "failed : {0} @ int<i32>",
                         "stack : pstk @ &own<array<struct_vm_entry, {(l `at_type` vm_entry) ++ replicate (Z.to_nat cap - length l) (uninit struct_vm_entry)}>>")]]
          [[rc::constraints("{Reach cs (nat_of subj) (Z.to_nat start) (St_of vpc vpos l) rt}",
                            "{0 ≤ rt < lim}", "{0 ≤ vpc ≤ max_int}", "{start ≤ vpos ≤ Z.of_nat (length subj)}",
                            "{(length l ≤ Z.to_nat cap)%nat}", "{Forall (entry_ok start (Z.of_nat (length subj))) l}",
                            "{code !! Z.to_nat vpc = Some (0, va, vb)}",
                            "{vb ≤ Z.of_nat (length subj) - vpos}", "{0 ≤ vi ≤ vb}",
                            "{∀ m, 0 ≤ m < vi → nth (Z.to_nat (vpos + m)) subj 0 = nth (Z.to_nat (va + m)) pool 0}")]]
          while (i < b) {
            c1 = subject[pos + i];
            c2 = strs[a + i];
            if (c1 != c2) {
              failed = 1;
              break;
            }
            i = i + 1;
          }
          if (failed == 0) {
            pos = pos + b;
            pc = pc + 1;
          }
        }
        break;
      case 1:                       /* PUSH a: alternative (a, pos) */
        if (sp >= stack_cap) {
          return -15;
        }
        a = code[pc].a;
        stack[sp].pc = a;
        stack[sp].pos = pos;
        sp = sp + 1;
        pc = pc + 1;
        break;
      case 2:                       /* JUMP a */
        pc = code[pc].a;
        break;
      case 9:                       /* END: the match length */
        return pos - start;
      default:                      /* FAIL (3); no other opcode in the slice */
        failed = 1;
        break;
      }
    } else {
      failed = 1;                   /* outside the code: as OP_FAIL */
    }
    if (failed != 0) {
      /* STACK_POP, then CHECK_RETRY_LIMIT_IN_MATCH (regexec.c:4674-4677) */
      retries = retries + 1;
      if (retries >= retry_limit) {
        return -17;
      }
      if (sp == 0) {
        return -1;                  /* popped the OP_FINISH sentinel */
      }
      sp = sp - 1;
      pc = stack[sp].pc;
      pos = stack[sp].pos;
    }
  }
}
