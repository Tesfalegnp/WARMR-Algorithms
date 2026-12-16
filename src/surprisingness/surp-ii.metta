;; =============================================================================
;; src/surprisingness/surp-ii.metta
;; =============================================================================
;; Purpose:
;;   Implements Surprisingness_II from Paper A (Ke et al., Sec. III.B, Def. 2):
;;     P_sup(S*_i, S) = P(S*_i) * P(B) / P(W)
;;     Surp_II(S)     = min_{S*_i in Super_2(S)} |P(S) - P_sup(S*_i, S)| / P_sup(S*_i, S)
;;   where S*_i is a Type-2 superpattern (abstraction/generalization of component B
;;   in S into W), NOT a Type-1 conjunctive superset S ^ C.
;;
;; Inputs Supported:
;;   - Probabilities: (SURP_PROB <pat> <p>) or (pattern-prob <pat> <p>)
;;   - Explicit Type-2 superpattern links:
;;       (type2-superpattern $S $S_star $B $W)
;;   - Optional automatic Type-2 discovery from shared prefix + taxonomy abstraction:
;;       (SURP_II_DISCOVER TRUE) with patterns (append $A $B) and (append $A $W)
;;       plus (abs-generalizes $W $B)
;;   - Evaluation requests: (SURP_II_REQ $pat)
;;
;; Edge Cases Handled:
;;   - No valid Type-2 superpattern (or all have P(W)=0 / P_sup=0 / missing):
;;     Paper A explicitly specifies Surp_II(S) = Null.
;;
;; Outputs:
;;   (surp-ii-of $pat $score_or_Null)
;;   (surp-ii-status $pat ok | no_type2_superpattern)
;;   (surp_result surprisingness-ii $pat $P_S $best_P_sup_or_Null $score_or_Null)
;;
;; Priority Namespace: warmr_surp s370..s395
;; =============================================================================

;; 1. Ensure SURP_PROB facts are indexed into pattern-prob (even if surp-i.metta not loaded)
(exec (warmr_surp s370 surp_ii_ingest_prob)
  (, (SURP_PROB $pat $p))
  (O (+ (pattern-prob $pat $p))))

;; Optional taxonomy-based Type-2 superpattern discovery:
;; Given S = (c1...cm) with block B = (c_b) inside S and A = remaining clauses,
;; if (abs-generalizes $W $B) holds and (append ($A $W)) is S*, register Type-2 link.
(exec (warmr_surp s371 surp_ii_discover_single_block)
  (, (SURP_II_DISCOVER TRUE)
     (SURP_II_REQ $S)
     (abs-generalizes $W $B)
     (pattern-prob $S_star $ps_star)
     (pattern-prob $W $pw)
     (pattern-prob $B $pb))
  (O (pure (surp-ii-has-b? $S $B $hasb) $hasb (is-member (' $B) (' $S)))
     (pure (surp-ii-rest $S $B $A) $A (subtraction-atom (' $S) (' ($B))))
     (pure (surp-ii-cand-star $S $B $W $S_cand) $S_cand (append (' ($A $W))))))

(exec (warmr_surp s372 surp_ii_discover_diff)
  (, (SURP_II_DISCOVER TRUE)
     (SURP_II_REQ $S)
     (surp-ii-has-b? $S $B true)
     (surp-ii-cand-star $S $B $W $S_cand)
     (pattern-prob $S_star $ps_star))
  (O (pure (surp-ii-star-diff $S $B $W $S_star $df) $df (subtraction-atom (' $S_cand) (' $S_star)))
     (pure (surp-ii-cand-len $S $B $W $S_star $cl) $cl (size-atom (' $S_cand)))
     (pure (surp-ii-star-len $S $B $W $S_star $sl) $sl (size-atom (' $S_star)))))

(exec (warmr_surp s373 surp_ii_discover_match_star)
  (, (surp-ii-star-diff $S $B $W $S_star $df)
     (surp-ii-cand-len $S $B $W $S_star $cl)
     (surp-ii-star-len $S $B $W $S_star $sl))
  (O (pure (surp-ii-star-same? $S $B $W $S_star $same) $same
       (eq_i64 (i64_from_string (size-atom (' $df))) (i64_from_string 0)))
     (pure (surp-ii-star-same-len? $S $B $W $S_star $slen) $slen
       (eq_i64 (i64_from_string $cl) (i64_from_string $sl)))))

(exec (warmr_surp s374 surp_ii_discover_emit)
  (, (surp-ii-star-same? $S $B $W $S_star true)
     (surp-ii-star-same-len? $S $B $W $S_star true))
  (O (+ (type2-superpattern $S $S_star ($B) $W))))

;; 2. Initialize pending evaluation per SURP_II_REQ (s375)
(exec (warmr_surp s375 surp_ii_init_req)
  (, (SURP_II_REQ $pat))
  (O (+ (surp-ii-pend $pat))))

;; 3. Evaluate P_sup(S*, S) = P(S*) * P(B) / P(W) and |P(S) - P_sup| / P_sup (s378..s384)
(exec (warmr_surp s378 surp_ii_check_pos_denoms)
  (, (surp-ii-pend $pat)
     (type2-superpattern $pat $S_star $B $W)
     (pattern-prob $pat $ps)
     (pattern-prob $S_star $p_star)
     (pattern-prob $B $pb)
     (pattern-prob $W $pw))
  (O (pure (surp-ii-valid-probs? $pat $S_star $B $W $ok) $ok
       (and_bool
         (gt_f64 (f64_from_string $pw) (f64_from_string 0.0))
         (and_bool
           (gt_f64 (f64_from_string $p_star) (f64_from_string 0.0))
           (gt_f64 (f64_from_string $pb) (f64_from_string 0.0)))))))

(exec (warmr_surp s379 surp_ii_compute_psup)
  (, (surp-ii-valid-probs? $pat $S_star $B $W true)
     (pattern-prob $S_star $p_star)
     (pattern-prob $B $pb)
     (pattern-prob $W $pw))
  (O (pure (surp-ii-psup $pat $S_star $psup) $psup
       (f64_to_string
         (div_f64
           (product_f64 (f64_from_string $p_star) (f64_from_string $pb))
           (f64_from_string $pw))))))

(exec (warmr_surp s380 surp_ii_compare_ps_psup)
  (, (pattern-prob $pat $ps)
     (surp-ii-psup $pat $S_star $psup))
  (O (pure (surp-ii-psup-pos? $pat $S_star $ok) $ok
       (gt_f64 (f64_from_string $psup) (f64_from_string 0.0)))
     (pure (surp-ii-ps-gt-psup? $pat $S_star $gt) $gt
       (gt_f64 (f64_from_string $ps) (f64_from_string $psup)))))

(exec (warmr_surp s381 surp_ii_score_pos_diff)
  (, (pattern-prob $pat $ps)
     (surp-ii-psup $pat $S_star $psup)
     (surp-ii-psup-pos? $pat $S_star true)
     (surp-ii-ps-gt-psup? $pat $S_star true))
  (O (pure (surp-ii-cand-score $pat $S_star $psup $score) $score
       (f64_to_string
         (div_f64
           (sub_f64 (f64_from_string $ps) (f64_from_string $psup))
           (f64_from_string $psup))))))

(exec (warmr_surp s381 surp_ii_score_neg_diff)
  (, (pattern-prob $pat $ps)
     (surp-ii-psup $pat $S_star $psup)
     (surp-ii-psup-pos? $pat $S_star true)
     (surp-ii-ps-gt-psup? $pat $S_star false))
  (O (pure (surp-ii-cand-score $pat $S_star $psup $score) $score
       (f64_to_string
         (div_f64
           (sub_f64 (f64_from_string $psup) (f64_from_string $ps))
           (f64_from_string $psup))))))

;; 4. Parallel pairwise minimization across all Type-2 superpatterns (s385..s392)
(exec (warmr_surp s385 surp_ii_find_dominated)
  (, (surp-ii-cand-score $pat $s1 $ps1 $d1)
     (surp-ii-cand-score $pat $s2 $ps2 $d2))
  (O (pure (surp-ii-gt? $pat $s1 $d1 $gt) $gt
       (gt_f64 (f64_from_string $d1) (f64_from_string $d2)))))

(exec (warmr_surp s386 surp_ii_drop_dominated)
  (, (surp-ii-gt? $pat $s1 $d1 true)
     (surp-ii-cand-score $pat $s1 $ps1 $d1))
  (O (- (surp-ii-cand-score $pat $s1 $ps1 $d1))))

(exec (warmr_surp s388 surp_ii_emit_final)
  (, (surp-ii-pend $pat)
     (pattern-prob $pat $ps)
     (surp-ii-cand-score $pat $s $psup $min_d))
  (O (- (surp-ii-pend $pat))
     (+ (surp-ii-of $pat $min_d))
     (+ (surp-ii-status $pat ok))
     (+ (surp_result surprisingness-ii $pat $ps $psup $min_d))))

(exec (warmr_surp s390 surp_ii_null_fallback_with_p)
  (, (surp-ii-pend $pat)
     (pattern-prob $pat $ps))
  (O (- (surp-ii-pend $pat))
     (+ (surp-ii-of $pat Null))
     (+ (surp-ii-status $pat no_type2_superpattern))
     (+ (surp_result surprisingness-ii $pat $ps Null Null))))

(exec (warmr_surp s391 surp_ii_null_fallback_no_p)
  (, (surp-ii-pend $pat))
  (O (- (surp-ii-pend $pat))
     (+ (surp-ii-of $pat Null))
     (+ (surp-ii-status $pat missing_pattern_probability))
     (+ (surp_result surprisingness-ii $pat 0.0 Null Null))))
