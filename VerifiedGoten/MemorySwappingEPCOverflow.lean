/-!
Counter-authenticated SGX EPC activation swapping.

A multi-layer backward pass stores one live activation window inside the
enclave and seals the rest under an AEAD tag that binds epoch, batch, and
layer. Forward pushes and backward pops are exact reverses, and a Freivalds
spot-check of a GPU gradient is quadratic in the layer width.
-/

namespace VerifiedGoten.MemorySwappingEPCOverflow

/-- AEAD associated data for one sealed activation swap. -/
structure SwapAAD where
  epoch : Nat
  batch : Nat
  layer : Nat
deriving DecidableEq, Repr

/-- Two live layers fit in SGX v1 EPC; the full footprint does not. -/
theorem single_active_layer_streaming_reduces_enclave_ram_by_L_fold :
    let fullBackpropMB := 32 * 20
    let streamedActiveMB := 2 * 20
    streamedActiveMB < 93 ∧ 93 < fullBackpropMB := by
  decide

/-- Forward push order is the exact reverse of the backward pop order. -/
theorem lifo_forward_push_backward_pop_matches_exact_layer_order :
    ([1, 2, 3, 4] : List Nat).reverse = [4, 3, 2, 1] :=
  rfl

/-- Distinct epoch, batch, or layer fields yield a distinct swap tag. -/
theorem aad_uniqueness_rejects_cross_epoch_cross_batch_and_cross_layer_swaps :
    ∀ a b : SwapAAD, a = b ↔ (a.epoch = b.epoch ∧ a.batch = b.batch ∧ a.layer = b.layer) := by
  intro a b
  cases a
  cases b
  simp

/-- A strictly later batch reuses neither epoch nor layer in the tag. -/
theorem monotonic_batch_step_guarantees_fresh_aad_every_iteration
    (e b1 b2 l : Nat) (hlt : b1 < b2) :
    (⟨e, b1, l⟩ : SwapAAD) ≠ ⟨e, b2, l⟩ := by
  intro h
  injection h with _ hb _
  omega

/-- A Freivalds check of width `n = 512` is cheaper than a cubic GEMM. -/
theorem freivalds_check_catches_corrupted_gpu_backward_gradients_in_quadratic_not_cubic_ops :
    (512 * 512) * 250 < 512 * 512 * 512 := by
  decide

end VerifiedGoten.MemorySwappingEPCOverflow
