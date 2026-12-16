;; =============================================================================
;; src/surprisingness/surp-i.metta
;; =============================================================================
;; Purpose:
;;   Implements Surprisingness_I from Paper A (Ke et al., Sec. III.A, Def. 1):
;;     Surp_I(S) = min_{pi in Pi*(S), all B in pi exist with P(B)>0}
;;                   |P(S) - prod_{B in pi} P(B)| / prod_{B in pi} P(B)
;;
;; Inputs Supported:
;;   - Explicit probabilities: (SURP_PROB <canon_pat> <prob>)
;;   - WARMR frequent patterns: (conj_frequent_pattern $sz <canon_pat> $sup)
;;                              paired with (SURP_DENOM <N>)
;;   - Evaluation trigger: (SURP_I_REQ <canon_pat>)
;;                         or (SURP_I_EVAL_ALL TRUE) for all SURP_PROB >= size 2
;;
;; Edge Cases Handled:
;;   - Single-clause patterns (|S| < 2) -> (surp-i-status $pat skipped_single_clause)
;;   - Incomplete databases / missing subpatterns or zero-probability subpatterns ->
;;     partition excluded automatically; if none applicable ->
;;     (surp-i-status $pat no_applicable_partition)
;;   - P(S) = 0 with valid E > 0 -> 1.0
;;
;; Outputs:
;;   (surp-i-of $pat $score)
;;   (surp-i-status $pat $status)
;;   (surp_result surprisingness-i $pat $P_S $best_expected $score)
;;
;; Priority Namespace: warmr_surp s340..s360
;; =============================================================================

;; 1. Ingest probability table (s340..s342)
(exec (warmr_surp s340 surp_i_ingest_explicit_prob)
  (, (SURP_PROB $pat $p))
  (O (+ (pattern-prob $pat $p))))

(exec (warmr_surp s340 surp_i_ingest_conj_prob)
  (, (SURP_DENOM $denom)
     (conj_frequent_pattern $sz $pat $sup))
  (O (pure (surp-i-denom-ok? $pat $denom $sup $ok) $ok
       (gt_f64 (f64_from_string $denom) (f64_from_string 0.0)))
     (pure (surp-i-conj-p-tmp $pat $p) $p
       (f64_to_string (div_f64 (f64_from_string $sup) (f64_from_string $denom))))))

(exec (warmr_surp s341 surp_i_commit_conj_prob)
  (, (surp-i-denom-ok? $pat $denom $sup true)
     (surp-i-conj-p-tmp $pat $p))
  (O (- (surp-i-denom-ok? $pat $denom $sup true))
     (- (surp-i-conj-p-tmp $pat $p))
     (+ (pattern-prob $pat $p))))

(exec (warmr_surp s341 surp_i_auto_req_freq)
  (, (SURP_I_EVAL_ALL TRUE)
     (conj_frequent_pattern $sz $pat $sup))
  (O (+ (SURP_I_REQ $pat))))

;; 2. Guard single-clause patterns and enumerate partitions (s342..s347)
(exec (warmr_surp s342 surp_i_check_size)
  (, (SURP_I_REQ $pat))
  (O (pure (surp-i-pat-len $pat $len) $len (size-atom (' $pat)))))

(exec (warmr_surp s343 surp_i_check_nontrivial)
  (, (SURP_I_REQ $pat)
     (surp-i-pat-len $pat $len)
     (DEF surp_i_dispatch_size_fn $dp $dt))
  (O (pure (surp-i-nontrivial? $pat $ok) $ok
       (gt_i64 (i64_from_string $len) (i64_from_string 1)))
     (+ (exec (warmr_surp s344 surp_i_dispatch_size) $dp $dt))))

(DEF surp_i_dispatch_size_fn
  (, (SURP_I_REQ $pat)
     (surp-i-nontrivial? $pat $ok))
  (O (+ (exec (warmr_surp s345 surp_i_skip_trivial)
          (, (surp-i-nontrivial? $p false))
          (O (+ (surp-i-status $p skipped_single_clause)))))
     (+ (exec (warmr_surp s345 surp_i_gen_partitions)
          (, (surp-i-nontrivial? $p true))
          (O (+ (surp-i-pend $p))
             (pure (surp-i-parts-walk $p $parts) $parts (partitions (' $p))))))))

(exec (warmr_surp s346 surp_i_unroll_partitions)
  (, (surp-i-parts-walk $pat $rem)
     (exec (warmr_surp s346 surp_i_unroll_partitions) $src $sink))
  (O (pure (surp-i-partition $pat $part) $part (car-atom (' $rem)))
     (pure (surp-i-parts-walk $pat $tail) $tail (cdr-atom (' $rem)))
     (- (surp-i-parts-walk $pat $rem))
     (+ (exec (warmr_surp s346 surp_i_unroll_partitions) $src $sink))))

;; 3. Multiply positive block probabilities per partition (s347..s351)
(exec (warmr_surp s347 surp_i_part_start)
  (, (surp-i-partition $pat $part)
     (DEF surp_i_blk_done_fn $dp $dt)
     (DEF surp_i_blk_step_fn $sp $st))
  (O (+ (surp-i-blk-acc $pat $part $part 1.0))
     (+ (exec (warmr_surp s348 surp_i_blk_done) $dp $dt))
     (+ (exec (warmr_surp s349 surp_i_blk_step) $sp $st))))

(DEF surp_i_blk_done_fn
  (, (surp-i-blk-acc $pat $part () $prod))
  (O (- (surp-i-blk-acc $pat $part () $prod))
     (+ (surp-i-part-expected $pat $part $prod))))

(DEF surp_i_blk_step_fn
  (, (surp-i-blk-acc $pat $part $rem $prod)
     (DEF surp_i_blk_resolve_fn $rp $rt))
  (O (pure (surp-i-blk-cur $pat $part $rem $blk) $blk (car-atom (' $rem)))
     (pure (surp-i-blk-rest $pat $part $rem $rest) $rest (cdr-atom (' $rem)))
     (- (surp-i-blk-acc $pat $part $rem $prod))
     (+ (surp-i-blk-pend $pat $part $rem $prod))
     (+ (exec (warmr_surp s350 surp_i_blk_resolve) $rp $rt))))

(DEF surp_i_blk_resolve_fn
  (, (surp-i-blk-pend $pat $part $rem $prod)
     (surp-i-blk-cur $pat $part $rem $blk)
     (surp-i-blk-rest $pat $part $rem $rest)
     (pattern-prob $blk $bp)
     (DEF surp_i_blk_done_fn $dp $dt)
     (DEF surp_i_blk_step_fn $sp $st))
  (O (pure (surp-i-blk-pos? $pat $part $blk $bp $ok) $ok
       (gt_f64 (f64_from_string $bp) (f64_from_string 0.0)))
     (+ (exec (warmr_surp s351 surp_i_blk_mul)
          (, (surp-i-blk-pend $p $pt $rm $pr)
             (surp-i-blk-cur $p $pt $rm $bl)
             (surp-i-blk-rest $p $pt $rm $rs)
             (surp-i-blk-pos? $p $pt $bl $bbp true))
          (O (pure (surp-i-blk-acc $p $pt $rs $npr) $npr
               (f64_to_string (product_f64 (f64_from_string $pr) (f64_from_string $bbp))))
             (- (surp-i-blk-pend $p $pt $rm $pr))
             (- (surp-i-blk-cur $p $pt $rm $bl))
             (- (surp-i-blk-rest $p $pt $rm $rs))
             (- (surp-i-blk-pos? $p $pt $bl $bbp true))
             (+ (exec (warmr_surp s348 surp_i_blk_done) $dp $dt))
             (+ (exec (warmr_surp s349 surp_i_blk_step) $sp $st)))))
     (+ (exec (warmr_surp s351 surp_i_blk_drop_zero)
          (, (surp-i-blk-pend $p $pt $rm $pr)
             (surp-i-blk-cur $p $pt $rm $bl)
             (surp-i-blk-rest $p $pt $rm $rs)
             (surp-i-blk-pos? $p $pt $bl $bbp false))
          (O (- (surp-i-blk-pend $p $pt $rm $pr))
             (- (surp-i-blk-cur $p $pt $rm $bl))
             (- (surp-i-blk-rest $p $pt $rm $rs))
             (- (surp-i-blk-pos? $p $pt $bl $bbp false)))))))

;; 4. Score applicable partitions: |P(S) - E| / E (s352..s354)
(exec (warmr_surp s352 surp_i_score_cmp)
  (, (pattern-prob $pat $ps)
     (surp-i-part-expected $pat $part $exp))
  (O (pure (surp-i-exp-pos? $pat $part $ok) $ok
       (gt_f64 (f64_from_string $exp) (f64_from_string 0.0)))
     (pure (surp-i-ps-gt-exp? $pat $part $gt) $gt
       (gt_f64 (f64_from_string $ps) (f64_from_string $exp)))))

(exec (warmr_surp s353 surp_i_score_pos_diff)
  (, (pattern-prob $pat $ps)
     (surp-i-part-expected $pat $part $exp)
     (surp-i-exp-pos? $pat $part true)
     (surp-i-ps-gt-exp? $pat $part true))
  (O (pure (surp-i-part-score $pat $part $exp $score) $score
       (f64_to_string
         (div_f64
           (sub_f64 (f64_from_string $ps) (f64_from_string $exp))
           (f64_from_string $exp))))))

(exec (warmr_surp s353 surp_i_score_neg_diff)
  (, (pattern-prob $pat $ps)
     (surp-i-part-expected $pat $part $exp)
     (surp-i-exp-pos? $pat $part true)
     (surp-i-ps-gt-exp? $pat $part false))
  (O (pure (surp-i-part-score $pat $part $exp $score) $score
       (f64_to_string
         (div_f64
           (sub_f64 (f64_from_string $exp) (f64_from_string $ps))
           (f64_from_string $exp))))))

;; 5. Parallel pairwise elimination to select exact minimum (s355..s360)
(exec (warmr_surp s355 surp_i_find_dominated)
  (, (surp-i-part-score $pat $pt1 $e1 $d1)
     (surp-i-part-score $pat $pt2 $e2 $d2))
  (O (pure (surp-i-gt? $pat $pt1 $d1 $gt) $gt
       (gt_f64 (f64_from_string $d1) (f64_from_string $d2)))))

(exec (warmr_surp s356 surp_i_drop_dominated)
  (, (surp-i-gt? $pat $pt1 $d1 true)
     (surp-i-part-score $pat $pt1 $e1 $d1))
  (O (- (surp-i-part-score $pat $pt1 $e1 $d1))))

(exec (warmr_surp s357 surp_i_emit_final)
  (, (surp-i-pend $pat)
     (pattern-prob $pat $ps)
     (surp-i-part-score $pat $pt $exp $min_d))
  (O (- (surp-i-pend $pat))
     (+ (surp-i-of $pat $min_d))
     (+ (surp-i-status $pat ok))
     (+ (surp_result surprisingness-i $pat $ps $exp $min_d))))

(exec (warmr_surp s358 surp_i_no_applicable_fallback)
  (, (surp-i-pend $pat))
  (O (- (surp-i-pend $pat))
     (+ (surp-i-status $pat no_applicable_partition))))
