;; =============================================================================
;; src/surprisingness/jsd/distance.metta
;; =============================================================================
;; Purpose:
;;   Computes the Jensen-Shannon distance sqrt(D_JS(P || Q)) (in [0, 1] bits)
;;   from the symmetric Jensen-Shannon divergence in divergence.metta.
;;   Separately preserves both jsd-divergence-of and jsd-distance-of / do-jsd-of,
;;   and emits pattern-level jsd-surp-of and WARMR surp_result records.
;;
;; Outputs:
;;   (jsd-distance-of $left_tv $right_tv $bins $distance)
;;   (do-jsd-of $left_tv $right_tv $bins $distance)
;;   (do-jsd-of $left_tv $right_tv $distance)
;;   (jsd-surp-of $pattern $distance)
;;   (surp_result jsd $pattern $support $emp_tv $est_tv ($div $distance))
;;
;; Priority Namespace: warmr_surp s326..s335
;; =============================================================================

(exec (warmr_surp s326 jsd_distance_from_divergence)
  (, (do-jsd-request $left_tv $right_tv $bins)
     (jsd-divergence-of $left_tv $right_tv $bins $div))
  (O (pure (jsd-distance-of $left_tv $right_tv $bins $dist) $dist
       (f64_to_string (sqrt_f64 (f64_from_string $div))))
     (pure (do-jsd-of $left_tv $right_tv $bins $dist2) $dist2
       (f64_to_string (sqrt_f64 (f64_from_string $div))))
     (pure (do-jsd-of $left_tv $right_tv $dist3) $dist3
       (f64_to_string (sqrt_f64 (f64_from_string $div))))))

(exec (warmr_surp s328 jsd_surp_result)
  (, (emp-tv-of $pattern $emp_tv)
     (est-tv-of $pattern $est_tv)
     (jsd-divergence-of $emp_tv $est_tv $div)
     (do-jsd-of $emp_tv $est_tv $dist))
  (O (+ (jsd-surp-of $pattern $dist))
     (+ (jsd-divergence-pattern-of $pattern $div))))

(exec (warmr_surp s330 jsd_emit_warmr_result)
  (, (isurp-pattern $pattern $sup)
     (emp-tv-of $pattern $emp_tv)
     (est-tv-of $pattern $est_tv)
     (jsd-divergence-pattern-of $pattern $div)
     (jsd-surp-of $pattern $dist))
  (O (+ (surp_result jsd $pattern $sup $emp_tv $est_tv ($div $dist)))))
