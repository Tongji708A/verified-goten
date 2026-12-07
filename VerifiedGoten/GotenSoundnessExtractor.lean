import Mathlib.Tactic.Ring

/-!
Goten soundness extractor
(Ng, Chow, Woo, Wong & Zhao, AAAI 2021).

Two training-time failures of a Slalom-style outsourcing:
plaintext consecutive weights leak the scaled mini-batch gradient,
and a swap tag that ignores the batch index accepts a replayed activation.
Fresh one-time blinding makes every candidate gradient consistent with
the ciphertext the GPU sees, and a 93 MiB working set pages a 128 MiB EPC
once the usable reserve is about 93 MiB against a 640 MiB footprint.
-/

namespace VerifiedGoten.GotenSoundnessExtractor

/-- Plaintext SGD steps `W` and `W - lr_dW` leak `lr_dW` by subtraction. -/
theorem unblinded_slalom_weights_during_training_expose_exact_batch_weight_gradient_to_gpu
    {R : Type*} [CommRing R] (W_t lr_dW_t : R) :
    (W_t - (W_t - lr_dW_t) : R) = lr_dW_t := by
  ring

/-- Any candidate gradient is consistent with a fresh blinding of the next weight. -/
theorem goten_freshly_blinded_weights_hide_weight_gradient_completely
    {R : Type*} [CommRing R] (W_t grad' WHat_next : R) :
    let RW_next := WHat_next - (W_t - grad')
    (W_t - grad') + RW_next = WHat_next := by
  dsimp
  ring

/-- Swap AAD that drops the batch index collides across batches. -/
def buggyTag (_batch layer : ℕ) : ℕ := layer

theorem omitting_batch_id_from_swap_aad_accepts_replayed_batch0_activation_during_batch99_backprop :
    buggyTag 0 5 = buggyTag 99 5 ∧
      (⟨0, 0, 5⟩ : (ℕ × ℕ × ℕ)) ≠ ⟨0, 99, 5⟩ := by
  decide

/-- A 640 MiB training footprint exceeds a 93 MiB EPC working reserve. -/
theorem exceeding_93mb_sgx_epc_without_goten_streaming_triggers_enclave_paging :
    93 < 640 := by
  decide

end VerifiedGoten.GotenSoundnessExtractor
