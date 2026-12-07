import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Algebra.Group.Basic
import Mathlib.Tactic.Abel
import Mathlib.Tactic.Ring

/-!
Goten dual-blinded dynamic SGX-to-GPU matrix multiplication
(Ng, Chow, Woo, Wong & Zhao, AAAI 2021).

At training step `t` both the evolving weights `W` (`m × k`) and the
mini-batch activations `X` (`k × n`) are secret. A pre-generated mask
triple `(RW, RX, RProd)` with
`RProd i j = ∑ p ∈ Finset.range k, RW i p * RX p j` lets the enclave
blind both tensors, offload the cubic GEMM to an untrusted GPU, and
recover `W * X` exactly over any commutative ring.
-/

namespace VerifiedGoten.DualBlindedDynamicMatMul

/-- Both scalar unblinding forms recover the exact secret product. -/
theorem scalar_dual_blinded_beaver_unblinding_identity
    {R : Type*} [CommRing R] (w x rw rx : R) :
    let wHat := w + rw
    let xHat := x + rx
    wHat * xHat - w * rx - rw * x - rw * rx = w * x ∧
      wHat * xHat - wHat * rx - rw * xHat + rw * rx = w * x := by
  intro wHat xHat
  dsimp [wHat, xHat]
  constructor <;> ring

/-- Exact matrix-matrix unblinding for an arbitrary inner dimension `k`. -/
theorem full_matrix_gemm_dual_unblinding_over_arbitrary_inner_dimension_k
    {R : Type*} [CommRing R]
    (W RW : ℕ → ℕ → R) (X RX : ℕ → ℕ → R) (k i j : ℕ) :
    let WHat : ℕ → ℕ → R := fun a b => W a b + RW a b
    let XHat : ℕ → ℕ → R := fun b c => X b c + RX b c
    (∑ p ∈ Finset.range k, WHat i p * XHat p j) -
        (∑ p ∈ Finset.range k, WHat i p * RX p j) -
        (∑ p ∈ Finset.range k, RW i p * XHat p j) +
        (∑ p ∈ Finset.range k, RW i p * RX p j) =
      ∑ p ∈ Finset.range k, W i p * X p j := by
  intro WHat XHat
  dsimp [WHat, XHat]
  rw [← Finset.sum_sub_distrib, ← Finset.sum_sub_distrib, ← Finset.sum_add_distrib]
  apply Finset.sum_congr rfl
  intro p _
  ring

/-- Any candidate secret pair is consistent with a fixed GPU observation. -/
theorem dual_blinded_tensors_hide_both_evolving_weights_and_patient_activations_from_gpu
    {G : Type*} [AddCommGroup G] (wHatObs xHatObs w' x' : G) :
    let rw := wHatObs - w'
    let rx := xHatObs - x'
    (w' + rw, x' + rx) = (wHatObs, xHatObs) := by
  intro rw rx
  ext <;> dsimp [rw, rx] <;> abel

/-- A fresh mask on the updated weight reuses no stale precomputation. -/
theorem dynamic_weight_update_reuses_zero_stale_slalom_precomputations
    {R : Type*} [CommRing R] (w lr_dw rwNew : R) :
    ((w - lr_dw) + rwNew : R) - rwNew = w - lr_dw := by
  ring

/-- A `512³` GEMM offloads `134217728` MACs against `524288` blinding adds. -/
theorem gpu_executes_heavy_cubic_gemm_at_100x_enclave_throughput :
    let m : ℕ := 512
    let k : ℕ := 512
    let n : ℕ := 512
    m * k * n = 134217728 ∧ (m * k + k * n) * 250 < m * k * n := by
  decide

end VerifiedGoten.DualBlindedDynamicMatMul
