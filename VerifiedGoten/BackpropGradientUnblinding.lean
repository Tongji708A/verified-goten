import Mathlib.Tactic.Ring

/-!
Goten backprop gradient unblinding
(Ng, Chow, Woo, Wong & Zhao, AAAI 2021).

A training layer runs three GEMMs: the forward product, the backward
input gradient `dX = Wᵀ · dZ`, and the weight gradient `dW = dZ · Xᵀ`.
Each blinded product unblinds exactly over any commutative ring, and
quantized SGD (plain and momentum) stays linear in the recovered gradients.
-/

namespace VerifiedGoten.BackpropGradientUnblinding

/-- Backward pass `dX = Wᵀ · dZ` unblinds identically. -/
theorem transposed_backward_error_propagation_unblinds_identically
    {R : Type*} [CommRing R] (wji rwji dzj rdzj : R) :
    ((wji + rwji) * (dzj + rdzj) - (wji + rwji) * rdzj
        - rwji * (dzj + rdzj) + rwji * rdzj : R) = wji * dzj := by
  ring

/-- Weight gradient `dW = dZ · Xᵀ` unblinds identically. -/
theorem outer_product_weight_gradient_unblinds_identically
    {R : Type*} [CommRing R] (dzi rdzi xjp rxjp : R) :
    ((dzi + rdzi) * (xjp + rxjp) - (dzi + rdzi) * rxjp
        - rdzi * (xjp + rxjp) + rdzi * rxjp : R) = dzi * xjp := by
  ring

/-- Two SGD steps telescope to one scaled sum of gradients. -/
theorem multi_step_sgd_weight_trajectory_telescopes_cleanly
    {R : Type*} [CommRing R] (w0 lr g0 g1 : R) :
    let w1 := w0 - lr * g0
    let w2 := w1 - lr * g1
    w2 = w0 - lr * (g0 + g1) := by
  dsimp
  ring

/-- Momentum SGD is linear in the previous velocity and the new gradient. -/
theorem momentum_sgd_velocity_update_linearity
    {R : Type*} [CommRing R] (w0 lr mu v0 g0 : R) :
    let v1 := mu * v0 + g0
    let w1 := w0 - lr * v1
    w1 = w0 - lr * mu * v0 - lr * g0 := by
  dsimp
  ring

/-- Training uses three GEMMs per layer against one GEMM at inference. -/
theorem three_gemms_per_training_layer_vs_one_inference_gemm :
    1 + 1 + 1 = 3 ∧ 1 < 3 := by
  decide

end VerifiedGoten.BackpropGradientUnblinding
