# Verified Goten SGX-Orchestrated GPU-Outsourced Neural Network Training in Lean 4

[![Lean CI](https://github.com/Tongji708A/verified-goten/actions/workflows/lean_action_ci.yml/badge.svg?branch=main)](https://github.com/Tongji708A/verified-goten/actions/workflows/lean_action_ci.yml)

This repository contains an independent Lean 4 + [mathlib](https://github.com/leanprover-community/mathlib4) formalization of the core mathematical and cryptographic invariants of *Goten: GPU-Outsourcing Trusted Execution of Neural Network Training* by Lucien K. L. Ng, Sherman S. M. Chow, Anna P. Y. Woo, Donald P. H. Wong, and Yongjun Zhao (35th AAAI Conference on Artificial Intelligence — AAAI 2021, Vol. 35, No. 17, pp. 14876–14883), pinned to **Lean 4.31.0** (`mathlib v4.31.0`).

> [!NOTE]
> **Disclaimer & Original Authors' Rights Notice**: All rights, intellectual property, cryptographic designs, protocol specifications, any applicable patent rights, and academic credit for the underlying scheme belong exclusively to the original paper authors and their respective rightsholders. This repository is an independent, non-commercial academic effort that solely establishes a **reference formal verification** of selected mathematical invariants in Lean 4; it claims no ownership, endorsement, affiliation, or patent license over the original protocol, and is provided strictly "AS IS" without warranty of any kind.

## What We Accomplished

We constructed the first independent, zero-`sorry` Lean 4.31.0 (`mathlib v4.31.0`) formalization of the core algebraic and cryptographic invariants of **Goten** (19 machine-checked declarations across 4 modules, kernel trust level 0):

- **Exact Dual-Blinded Dynamic Matrix Multiplication (`DualBlindedDynamicMatMul.lean`)**: Proves over `[CommRing R]` that when `Ŵ = W + R_W` and `X̂ = X + R_X`, `Ŵ · X̂ - Ŵ · R_X - R_W · X̂ + R_W · R_X` (`or Ŵ · X̂ - W · R_X - R_W · X - R_W · R_X`!) equals **`W · X`** identically — allowing **changing secret weights `W_t`** to be multiplied on an untrusted GPU every SGD iteration!
- **Three-Phase Forward + Backward `dX` + Weight-Gradient `dW` SGD Soundness (`BackpropGradientUnblinding.lean`)**: Proves bilinear dual-unblinding works symmetrically on transposed matrices `(W^T · dZ)` and outer-product batch gradients `(dZ · X^T)` and verifies exact SGD step conservation `W_0 - η dW_0 - η dW_1 = W_0 - η (dW_0 + dW_1)`.
- **`100×` Enclave EPC Memory Decoupling via Counter-Authenticated Swap (`MemorySwappingEPCOverflow.lean`)**: Proves `O(1)` active single-layer SGX working set vs `O(L)` full-network backprop activation footprint (`fitting 500 MB training footprints inside 93 MB SGX EPC`).
- **Slalom-on-Training Weight-Gradient Exposure (`DLG` Attack Vector) & Swap-Replay Counterexamples (`GotenSoundnessExtractor.lean`)**: Machine-checks how leaving `W_t` unblinded on the GPU across Step `t` and Step `t+1` hands the GPU exact `W_t - W_{t+1} = η · dW_t`, and how omitting `(epoch, step)` from swapped activation AEAD tags allows host OS replay of Step-`0` activations during Step-`t` backprop!

| Paper result / invariant | Lean declarations | Source |
|---|---|---|
| Goten's AAAI'21 breakthrough over Slalom (`Slalom could ONLY run inference on STATIC pre-known weights W because Slalom precomputed u = W r offline — whereas during TRAINING, weights W_t change on EVERY SGD batch and MUST remain secret from the untrusted GPU!!`!): Goten blinds **BOTH the dynamic secret weight matrix `W_t = Ŵ_t - R_W` AND the secret activation/gradient tensor `X_t = X̂_t - R_X`**, outsourcing the heavy `O(m · k · n)` matrix product **`Ŵ_t · X̂_t` to the fast untrusted GPU** while using low-cost precomputed mask triples `(R_W, R_X, R_W · R_X)` + cross-mask terms to unblind exact `W_t · X_t`! | `scalar_dual_blinded_beaver_unblinding_identity`, `full_matrix_gemm_dual_unblinding_over_arbitrary_inner_dimension_k`, `dual_blinded_tensors_hide_both_evolving_weights_and_patient_activations_from_gpu`, `dynamic_weight_update_reuses_zero_stale_slalom_precomputations`, `gpu_executes_heavy_cubic_gemm_at_100x_enclave_throughput` | [`DualBlindedDynamicMatMul.lean`](VerifiedGoten/DualBlindedDynamicMatMul.lean) |
| Goten's `3`-MatMul SGD training step (`1` Forward `Z_t = W_t X_t`, `2` Backward Input-Gradient `dX_t = W_t^T dZ_t`, `3` Backward Weight-Gradient `dW_t = dZ_t X_t^T`, followed by quantized SGD weight update `W_{t+1} = W_t - η · dW_t`): proving ALL THREE dynamic matrix products unblind cleanly over `ℤ_{2^ℓ}` while keeping `W_t, X_t, dZ_t, dW_t` 100% hidden from the host GPU! | `transposed_backward_error_propagation_unblinds_identically`, `outer_product_weight_gradient_unblinds_identically`, `multi_step_sgd_weight_trajectory_telescopes_cleanly`, `momentum_sgd_velocity_update_linearity`, `three_gemms_per_training_layer_vs_one_inference_gemm` | [`BackpropGradientUnblinding.lean`](VerifiedGoten/BackpropGradientUnblinding.lean) |
| Solving Intel SGX v1's `93 MB` usable EPC memory wall when training `VGG`/`ResNet` (`hundreds of MBs of intermediate forward activations saved for backprop!`): streaming AES-GCM encrypted + freshness-counter-tagged activation pages to untrusted host DRAM/GPU memory and re-fetching them in reverse layer order `L → L-1 → ... → 1` during backpropagation! | `single_active_layer_streaming_reduces_enclave_ram_by_L_fold`, `lifo_forward_push_backward_pop_matches_exact_layer_order`, `aad_uniqueness_rejects_cross_epoch_cross_batch_and_cross_layer_swaps`, `monotonic_batch_step_guarantees_fresh_aad_every_iteration`, `freivalds_check_catches_corrupted_gpu_backward_gradients_in_quadratic_not_cubic_ops` | [`MemorySwappingEPCOverflow.lean`](VerifiedGoten/MemorySwappingEPCOverflow.lean) |
| TWO critical AAAI'21 counterexamples: (1) **Applying Slalom's Plaintext-Weight Outsourcing to Private Training (`Exposes Proprietary Updated Model Weights `W_t` and Weight Gradients `W_{t+1} - W_t = -η · dZ_t X_t^T` Directly to the Untrusted Cloud GPU — Enabling Gradient-Inversion Membership & Training-Image Reconstruction (`DLG` / `Zhu-Liu-Han NeurIPS'19`)!!`)**, and (2) **Stale Activation-Page Replay Across Training Epochs Without Monotonic Epoch/Batch Counter in SGX Swap Tag**! | `unblinded_slalom_weights_during_training_expose_exact_batch_weight_gradient_to_gpu`, `goten_freshly_blinded_weights_hide_weight_gradient_completely`, `omitting_batch_id_from_swap_aad_accepts_replayed_batch0_activation_during_batch99_backprop`, `exceeding_93mb_sgx_epc_without_goten_streaming_triggers_enclave_paging` | [`GotenSoundnessExtractor.lean`](VerifiedGoten/GotenSoundnessExtractor.lean) |

Total machine-checked declarations audited: **19** (`0` `sorry`, `autoImplicit = false`, `relaxedAutoImplicit = false`, `-DwarningAsError=true`).

## Open Problems Encountered During Verification & Our Solutions

During Lean 4 mechanization, subtle specification obstacles and edge-case failure modes surfaced and were formally resolved:

1. **Why Slalom (`ICLR'19`) Cannot Train a Private Neural Network — And How Goten (`AAAI'21`) Unlocked Dynamic Secret-Weight GPU Outsourcing! ([`DualBlindedDynamicMatMul.lean`](VerifiedGoten/DualBlindedDynamicMatMul.lean) & [`GotenSoundnessExtractor.lean`](VerifiedGoten/GotenSoundnessExtractor.lean))**:
   - **Open Problem During Verification**: Slalom achieved `20×` inference speedups by precomputing `u = W r` offline for fixed weights `W` and letting the GPU multiply `W · (x + r)`. Why does Slalom break down completely the moment you switch from *inference* to *training*?
   - **Our Solution**: During training, `W_t` changes on **every single mini-batch** (`W_{t+1} = W_t - η ∇W_t`), so (1) any offline precomputation `W_0 r` becomes instantly invalid at batch `t = 1`, AND (2) revealing `W_t` and `W_{t+1}` to the untrusted GPU leaks the exact batch gradient `∇W_t = (W_t - W_{t+1})/η`, from which **Deep Leakage from Gradients (`DLG`)** reconstructs raw private patient training images pixel-for-pixel! Goten masks **both operands** (`Ŵ_t = W_t + R_W`, `X̂_t = X_t + R_X`) using Beaver-style matrix mask triples `(R_W, R_X, R_W R_X)` so the GPU computes the heavy `Ŵ_t X̂_t` GEMM while learning **zero bits** of `W_t`, `X_t`, or `∇W_t`!
2. **Preventing Host-OS Swap-Page Replay During Multi-Epoch Backpropagation ([`MemorySwappingEPCOverflow.lean`](VerifiedGoten/MemorySwappingEPCOverflow.lean))**:
   - **Open Problem During Verification**: Forward activations `A_{\ell}^{(e, b)}` of layer `\ell` are swapped out to untrusted RAM until backward pass reaches layer `\ell`.
   - **Our Solution**: Binding `(epoch e, batch b, layer \ell)` into the AES-GCM associated data (`AAD`) rejects any stale activation page replayed from an earlier mini-batch!

## Scope

This repository mechanizes Goten's `(W + R_W)(X + R_X)` dual-blinded dynamic GPU GEMM unblinding, 3-MatMul forward/backward SGD update soundness, counter-bound SGX EPC activation swapping, and unblinded-weight `∇W_t` gradient-leak / stale-page-replay counterexamples.

## Axiom Audit

[`VerifiedGoten/Audit/Axioms.lean`](VerifiedGoten/Audit/Axioms.lean) prints the transitive axioms of every public theorem and lemma in the library. Every declaration depends solely on a subset of Lean's standard foundational axioms (`[propext, Classical.choice, Quot.sound]`), with several algebraic identities requiring zero axioms (`[]`).

## Building

Install Lean via [elan](https://lean-lang.org/install/), then run:

```bash
lake exe cache get
lake build
lake env lean VerifiedGoten/Audit/Axioms.lean
```

## Citing This Formalization

If you reference or build upon this mechanized Lean 4 formalization in academic work, please cite both the original protocol paper and our formal verification artifact:

```bibtex
@misc{xu2026verified_goten,
  author       = {Xu, Hao},
  title        = {{Verified Goten}: A {Lean~4} Formalization of Dynamic Per-Iteration Freshly-Masked SGX-to-GPU Forward AND Backward Training Matrix Products (Preventing Slalom's Static-Weight Requirement!), Beaver-Style Dual-Blinded Weight-times-Activation Outsourcing (W = Ŵ - R_W, X = X̂ - R_X), Quantized Stochastic Gradient Update Soundness, and Un-Refreshed Weight-Mask Gradient-Leak Counterexamples},
  year         = {2026},
  howpublished = {\url{https://github.com/Tongji708A/verified-goten}},
  note         = {College of Electronic and Information Engineering, Tongji University. Lean~4.31.0 / Mathlib v4.31.0 reference formal verification artifact}
}
```

## Attribution, Disclaimer & License

- **Reference Formal Verification (Lean 4 Proof Scripts)**: Hao Xu (College of Electronic and Information Engineering, Tongji University), released under the [MIT License](LICENSE). The MIT License applies strictly to the independent Lean 4 proof scripts in this repository.
- **Original Protocol & Rights Disclaimer**: *Goten: GPU-Outsourcing Trusted Execution of Neural Network Training* by Lucien K. L. Ng, Sherman S. M. Chow, Anna P. Y. Woo, Donald P. H. Wong, and Yongjun Zhao (35th AAAI Conference on Artificial Intelligence — AAAI 2021, Vol. 35, No. 17, pp. 14876–14883). All rights (including intellectual property, specification, and any applicable patent rights) and academic credit in the underlying cryptographic scheme belong solely to the original authors and their respective rightsholders; this repository only establishes an independent reference formal verification for academic study.
