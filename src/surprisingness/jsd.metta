;; =============================================================================
;; src/compatibility/surp/mm2-jsd.metta
;; =============================================================================
;; Purpose:
;;   MM2-compatible Beta-CDF Jensen-Shannon distance (`do-jsd-of`, `jsd-surp-of`)
;;   and divergence (`jsd-divergence-of` = JSD^2).
;;   Matches Pattern Miner MM2:
;;   - `jsd-default-bins`: 10
;;   - `jsd-kld-epsilon`: 1e-32
;;   - `beta_cdf_f64` over bins 1..B
;;   - `do-jsd-of $l $r $jsd` = sqrt((KLD(L||M) + KLD(R||M)) / 2.0)
;;   - `jsd-divergence-of $l $r $div` = (KLD(L||M) + KLD(R||M)) / 2.0
;; =============================================================================

(jsd-default-bins 10)
(jsd-kld-epsilon 1e-32)

;; 1. Beta CDF sampling
(exec (surp s300 jsd-cdf-count-stv)
    (, (jsd-cdf-request (STV $strength $confidence) $bins))
    (O
        (pure (jsd-tv-count (STV $strength $confidence) $count) $count
            (f64_to_string
                (div_f64
                    (product_f64 (f64_from_string 800.0) (min_f64 (f64_from_string $confidence) (f64_from_string 0.9999998)))
                    (sub_f64 (f64_from_string 1.0) (min_f64 (f64_from_string $confidence) (f64_from_string 0.9999998))))))))

(exec (surp s300 jsd-cdf-count-emptv)
    (, (jsd-cdf-request (EMPTV $strength $confidence) $bins))
    (O
        (pure (jsd-tv-count (EMPTV $strength $confidence) $count) $count
            (f64_to_string
                (div_f64
                    (product_f64 (f64_from_string 800.0) (min_f64 (f64_from_string $confidence) (f64_from_string 0.9999998)))
                    (sub_f64 (f64_from_string 1.0) (min_f64 (f64_from_string $confidence) (f64_from_string 0.9999998))))))))

(exec (surp s301 jsd-cdf-alpha-beta-stv)
    (, (jsd-tv-count (STV $strength $confidence) $count))
    (O
        (pure (jsd-tv-alpha (STV $strength $confidence) $alpha) $alpha
            (f64_to_string (sum_f64 (f64_from_string 1.0) (product_f64 (f64_from_string $strength) (f64_from_string $count)))))
        (pure (jsd-tv-beta (STV $strength $confidence) $beta) $beta
            (f64_to_string (sum_f64 (f64_from_string 1.0) (sub_f64 (f64_from_string $count) (product_f64 (f64_from_string $strength) (f64_from_string $count))))))))

(exec (surp s301 jsd-cdf-alpha-beta-emptv)
    (, (jsd-tv-count (EMPTV $strength $confidence) $count))
    (O
        (pure (jsd-tv-alpha (EMPTV $strength $confidence) $alpha) $alpha
            (f64_to_string (sum_f64 (f64_from_string 1.0) (product_f64 (f64_from_string $strength) (f64_from_string $count)))))
        (pure (jsd-tv-beta (EMPTV $strength $confidence) $beta) $beta
            (f64_to_string (sum_f64 (f64_from_string 1.0) (sub_f64 (f64_from_string $count) (product_f64 (f64_from_string $strength) (f64_from_string $count))))))))

(exec (surp s302 jsd-cdf-start)
    (, (jsd-cdf-request $tv $bins)
       (jsd-tv-alpha $tv $alpha)
       (jsd-tv-beta $tv $beta)
       (DEF jsd-cdf-check $check-p $check-t))
    (O
        (+ (jsd-cdf-acc $tv $bins $alpha $beta 0 ()))
        (+ (exec (surp s303 jsd-cdf-check) $check-p $check-t))))

(DEF jsd-cdf-check
    (, (jsd-cdf-acc $tv $bins $alpha $beta $index $cdf-list)
       (DEF jsd-cdf-step $step-p $step-t)
       (DEF jsd-cdf-final $final-p $final-t))
    (O
        (pure (jsd-cdf-state $tv $bins $alpha $beta $index $state) $state
            (ifnz (gte_i32 (i32_from_string $index) (i32_from_string $bins)) then done else more))
        (+ (exec (surp s304 jsd-cdf-step) $step-p $step-t))
        (+ (exec (surp s305 jsd-cdf-final) $final-p $final-t))))

(DEF jsd-cdf-step
    (, (jsd-cdf-acc $tv $bins $alpha $beta $index $cdf-list)
       (jsd-cdf-state $tv $bins $alpha $beta $index more)
       (DEF jsd-cdf-continue $continue-p $continue-t))
    (O
        (pure (jsd-cdf-value $tv $bins $index $value) $value
            (f64_to_string
                (beta_cdf_f64 (f64_from_string $alpha) (f64_from_string $beta)
                    (div_f64 (f64_from_string (i32_to_string (sum_i32 (i32_from_string $index) (i32_one)))) (f64_from_string $bins)))))
        (pure (jsd-cdf-next-index $tv $bins $index $next-index) $next-index
            (i32_to_string (sum_i32 (i32_from_string $index) (i32_one))))
        (- (jsd-cdf-acc $tv $bins $alpha $beta $index $cdf-list))
        (- (jsd-cdf-state $tv $bins $alpha $beta $index more))
        (+ (jsd-cdf-pending $tv $bins $alpha $beta $index $cdf-list))
        (+ (exec (surp s304 jsd-cdf-continue) $continue-p $continue-t))))

(DEF jsd-cdf-continue
    (, (jsd-cdf-pending $tv $bins $alpha $beta $index $cdf-list)
       (jsd-cdf-value $tv $bins $index $value)
       (jsd-cdf-next-index $tv $bins $index $next-index)
       (DEF jsd-cdf-check $check-p $check-t))
    (O
        (pure (jsd-cdf-acc $tv $bins $alpha $beta $next-index $next-list) $next-list
            (append (' ($cdf-list ($value)))))
        (- (jsd-cdf-pending $tv $bins $alpha $beta $index $cdf-list))
        (- (jsd-cdf-value $tv $bins $index $value))
        (- (jsd-cdf-next-index $tv $bins $index $next-index))
        (+ (exec (surp s303 jsd-cdf-check) $check-p $check-t))))

(DEF jsd-cdf-final
    (, (jsd-cdf-acc $tv $bins $alpha $beta $index $cdf-list)
       (jsd-cdf-state $tv $bins $alpha $beta $index done))
    (O
        (- (jsd-cdf-acc $tv $bins $alpha $beta $index $cdf-list))
        (- (jsd-cdf-state $tv $bins $alpha $beta $index done))
        (+ (jsd-cdf-of $tv $bins $cdf-list))))

;; 2. Average CDF
(exec (surp s310 jsd-average-cdf-start)
    (, (jsd-average-cdf-request $left-cdf $right-cdf)
       (DEF jsd-average-cdf-step $step-p $step-t)
       (DEF jsd-average-cdf-final $final-p $final-t))
    (O
        (+ (jsd-average-cdf-acc $left-cdf $right-cdf $left-cdf $right-cdf ()))
        (+ (exec (surp s311 jsd-average-cdf-step) $step-p $step-t))
        (+ (exec (surp s312 jsd-average-cdf-final) $final-p $final-t))))

(DEF jsd-average-cdf-step
    (, (jsd-average-cdf-acc $left-cdf $right-cdf $left-rem $right-rem $out)
       (DEF jsd-average-cdf-decons $decons-p $decons-t))
    (O
        (pure (jsd-average-cdf-left-head $left-cdf $right-cdf $left-rem $right-rem $left-head) $left-head (car-atom (' $left-rem)))
        (pure (jsd-average-cdf-right-head $left-cdf $right-cdf $left-rem $right-rem $right-head) $right-head (car-atom (' $right-rem)))
        (pure (jsd-average-cdf-left-rest $left-cdf $right-cdf $left-rem $right-rem $left-rest) $left-rest (cdr-atom (' $left-rem)))
        (pure (jsd-average-cdf-right-rest $left-cdf $right-cdf $left-rem $right-rem $right-rest) $right-rest (cdr-atom (' $right-rem)))
        (+ (jsd-average-cdf-deconsed $left-cdf $right-cdf $left-rem $right-rem $out))
        (+ (exec (surp s311 jsd-average-cdf-decons) $decons-p $decons-t))))

(DEF jsd-average-cdf-decons
    (, (jsd-average-cdf-acc $left-cdf $right-cdf $left-rem $right-rem $out)
       (jsd-average-cdf-deconsed $left-cdf $right-cdf $left-rem $right-rem $out)
       (jsd-average-cdf-left-head $left-cdf $right-cdf $left-rem $right-rem $left-head)
       (jsd-average-cdf-right-head $left-cdf $right-cdf $left-rem $right-rem $right-head)
       (jsd-average-cdf-left-rest $left-cdf $right-cdf $left-rem $right-rem $left-rest)
       (jsd-average-cdf-right-rest $left-cdf $right-cdf $left-rem $right-rem $right-rest)
       (DEF jsd-average-cdf-value-step $value-p $value-t))
    (O
        (- (jsd-average-cdf-acc $left-cdf $right-cdf $left-rem $right-rem $out))
        (- (jsd-average-cdf-deconsed $left-cdf $right-cdf $left-rem $right-rem $out))
        (- (jsd-average-cdf-left-head $left-cdf $right-cdf $left-rem $right-rem $left-head))
        (- (jsd-average-cdf-right-head $left-cdf $right-cdf $left-rem $right-rem $right-head))
        (- (jsd-average-cdf-left-rest $left-cdf $right-cdf $left-rem $right-rem $left-rest))
        (- (jsd-average-cdf-right-rest $left-cdf $right-cdf $left-rem $right-rem $right-rest))
        (+ (jsd-average-cdf-pending $left-cdf $right-cdf $left-rest $right-rest $out $left-head $right-head))
        (+ (exec (surp s311 jsd-average-cdf-value-step) $value-p $value-t))))

(DEF jsd-average-cdf-value-step
    (, (jsd-average-cdf-pending $left-cdf $right-cdf $left-rest $right-rest $out $left-head $right-head)
       (DEF jsd-average-cdf-continue $continue-p $continue-t))
    (O
        (pure (jsd-average-cdf-value $left-cdf $right-cdf $left-rest $right-rest $out $value) $value
            (f64_to_string (div_f64 (sum_f64 (f64_from_string $left-head) (f64_from_string $right-head)) (f64_from_string 2.0))))
        (+ (exec (surp s311 jsd-average-cdf-continue) $continue-p $continue-t))))

(DEF jsd-average-cdf-continue
    (, (jsd-average-cdf-pending $left-cdf $right-cdf $left-rest $right-rest $out $left-head $right-head)
       (jsd-average-cdf-value $left-cdf $right-cdf $left-rest $right-rest $out $value)
       (DEF jsd-average-cdf-step $step-p $step-t)
       (DEF jsd-average-cdf-final $final-p $final-t))
    (O
        (pure (jsd-average-cdf-acc $left-cdf $right-cdf $left-rest $right-rest $next-out) $next-out (append (' ($out ($value)))))
        (- (jsd-average-cdf-pending $left-cdf $right-cdf $left-rest $right-rest $out $left-head $right-head))
        (- (jsd-average-cdf-value $left-cdf $right-cdf $left-rest $right-rest $out $value))
        (+ (exec (surp s311 jsd-average-cdf-step) $step-p $step-t))
        (+ (exec (surp s312 jsd-average-cdf-final) $final-p $final-t))))

(DEF jsd-average-cdf-final
    (, (jsd-average-cdf-acc $left-cdf $right-cdf () () $out))
    (O (- (jsd-average-cdf-acc $left-cdf $right-cdf () () $out)) (+ (jsd-average-cdf-of $left-cdf $right-cdf $out))))

;; 3. KLD
(exec (surp s320 jsd-kld-identical)
    (, (jsd-kld-request $cdf $cdf))
    (, (jsd-kld-of $cdf $cdf 0.0)))

(exec (surp s320 jsd-kld-start)
    (, (jsd-kld-request $left-cdf $right-cdf)
       (DEF jsd-kld-size $size-p $size-t))
    (O
        (+ (jsd-kld-acc $left-cdf $right-cdf $left-cdf $right-cdf 0.0 0.0 0.0))
        (+ (exec (surp s321 jsd-kld-size) $size-p $size-t))))

(DEF jsd-kld-size
    (, (jsd-kld-acc $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum)
       (DEF jsd-kld-compare-size $compare-p $compare-t))
    (O
        (pure (jsd-kld-left-size $left-cdf $right-cdf $left-rem $right-rem $left-size) $left-size (size-atom (' $left-rem)))
        (pure (jsd-kld-right-size $left-cdf $right-cdf $left-rem $right-rem $right-size) $right-size (size-atom (' $right-rem)))
        (+ (exec (surp s322 jsd-kld-compare-size) $compare-p $compare-t))))

(DEF jsd-kld-compare-size
    (, (jsd-kld-acc $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum)
       (jsd-kld-left-size $left-cdf $right-cdf $left-rem $right-rem $left-size)
       (jsd-kld-right-size $left-cdf $right-cdf $left-rem $right-rem $right-size)
       (DEF jsd-kld-state $state-p $state-t))
    (O
        (pure (jsd-kld-left-has-items $left-cdf $right-cdf $left-rem $right-rem $has-items) $has-items
            (gt_i32 (i32_from_string $left-size) (i32_from_string 0)))
        (- (jsd-kld-left-size $left-cdf $right-cdf $left-rem $right-rem $left-size))
        (- (jsd-kld-right-size $left-cdf $right-cdf $left-rem $right-rem $right-size))
        (+ (exec (surp s323 jsd-kld-state) $state-p $state-t))))

(DEF jsd-kld-state
    (, (jsd-kld-left-has-items $left-cdf $right-cdf $left-rem $right-rem $has-items)
       (DEF jsd-kld-state-done $done-p $done-t)
       (DEF jsd-kld-state-more $more-p $more-t))
    (O
        (+ (exec (surp s324 jsd-kld-state-done) $done-p $done-t))
        (+ (exec (surp s324 jsd-kld-state-more) $more-p $more-t))))

(DEF jsd-kld-state-done
    (, (jsd-kld-left-has-items $left-cdf $right-cdf $left-rem $right-rem false)
       (DEF jsd-kld-final $final-p $final-t))
    (O
        (- (jsd-kld-left-has-items $left-cdf $right-cdf $left-rem $right-rem false))
        (+ (jsd-kld-loop-state $left-cdf $right-cdf $left-rem $right-rem done))
        (+ (exec (surp s323 jsd-kld-final) $final-p $final-t))))

(DEF jsd-kld-state-more
    (, (jsd-kld-left-has-items $left-cdf $right-cdf $left-rem $right-rem true)
       (DEF jsd-kld-step $step-p $step-t))
    (O
        (- (jsd-kld-left-has-items $left-cdf $right-cdf $left-rem $right-rem true))
        (+ (jsd-kld-loop-state $left-cdf $right-cdf $left-rem $right-rem more))
        (+ (exec (surp s324 jsd-kld-step) $step-p $step-t))))

(DEF jsd-kld-step
    (, (jsd-kld-acc $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum)
       (jsd-kld-loop-state $left-cdf $right-cdf $left-rem $right-rem more)
       (jsd-kld-epsilon $epsilon)
       (DEF jsd-kld-decons $decons-p $decons-t))
    (O
        (pure (jsd-kld-left-head $left-cdf $right-cdf $left-rem $right-rem $left-head) $left-head (car-atom (' $left-rem)))
        (pure (jsd-kld-right-head $left-cdf $right-cdf $left-rem $right-rem $right-head) $right-head (car-atom (' $right-rem)))
        (pure (jsd-kld-left-rest $left-cdf $right-cdf $left-rem $right-rem $left-rest) $left-rest (cdr-atom (' $left-rem)))
        (pure (jsd-kld-right-rest $left-cdf $right-cdf $left-rem $right-rem $right-rest) $right-rest (cdr-atom (' $right-rem)))
        (- (jsd-kld-loop-state $left-cdf $right-cdf $left-rem $right-rem more))
        (+ (jsd-kld-deconsed $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum))
        (+ (exec (surp s323 jsd-kld-decons) $decons-p $decons-t))))

(DEF jsd-kld-decons
    (, (jsd-kld-acc $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum)
       (jsd-kld-deconsed $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum)
       (jsd-kld-left-head $left-cdf $right-cdf $left-rem $right-rem $left-head)
       (jsd-kld-right-head $left-cdf $right-cdf $left-rem $right-rem $right-head)
       (jsd-kld-left-rest $left-cdf $right-cdf $left-rem $right-rem $left-rest)
       (jsd-kld-right-rest $left-cdf $right-cdf $left-rem $right-rem $right-rest)
       (DEF jsd-kld-prob-step $prob-p $prob-t))
    (O
        (- (jsd-kld-acc $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum))
        (- (jsd-kld-deconsed $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum))
        (- (jsd-kld-left-head $left-cdf $right-cdf $left-rem $right-rem $left-head))
        (- (jsd-kld-right-head $left-cdf $right-cdf $left-rem $right-rem $right-head))
        (- (jsd-kld-left-rest $left-cdf $right-cdf $left-rem $right-rem $left-rest))
        (- (jsd-kld-right-rest $left-cdf $right-cdf $left-rem $right-rem $right-rest))
        (+ (jsd-kld-prob-pending $left-cdf $right-cdf $left-rest $right-rest $last-left $last-right $sum $left-head $right-head))
        (+ (exec (surp s322 jsd-kld-prob-step) $prob-p $prob-t))))

(DEF jsd-kld-prob-step
    (, (jsd-kld-prob-pending $left-cdf $right-cdf $left-rest $right-rest $last-left $last-right $sum $left-head $right-head)
       (DEF jsd-kld-classify $classify-p $classify-t))
    (O
        (pure (jsd-kld-left-prob $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $lp) $lp
            (f64_to_string (sub_f64 (f64_from_string $left-head) (f64_from_string $last-left))))
        (pure (jsd-kld-right-prob $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $rp) $rp
            (f64_to_string (sub_f64 (f64_from_string $right-head) (f64_from_string $last-right))))
        (pure (jsd-kld-left-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $left-pos) $left-pos
            (gt_f64 (sub_f64 (f64_from_string $left-head) (f64_from_string $last-left)) (f64_from_string 1e-32)))
        (pure (jsd-kld-right-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $right-pos) $right-pos
            (gt_f64 (sub_f64 (f64_from_string $right-head) (f64_from_string $last-right)) (f64_from_string 1e-32)))
        (+ (jsd-kld-pending $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum))
        (- (jsd-kld-prob-pending $left-cdf $right-cdf $left-rest $right-rest $last-left $last-right $sum $left-head $right-head))
        (+ (exec (surp s322 jsd-kld-classify) $classify-p $classify-t))))

(DEF jsd-kld-classify
    (, (jsd-kld-pending $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum)
       (jsd-kld-left-prob $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $lp)
       (jsd-kld-right-prob $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $rp)
       (DEF jsd-kld-branch-use $use-p $use-t)
       (DEF jsd-kld-branch-skip-left $skip-left-p $skip-left-t)
       (DEF jsd-kld-branch-skip-right $skip-right-p $skip-right-t))
    (O
        (- (jsd-kld-left-prob $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $lp))
        (- (jsd-kld-right-prob $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $rp))
        (+ (jsd-kld-classified $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $lp $rp))
        (+ (exec (surp s322 jsd-kld-branch-use) $use-p $use-t))
        (+ (exec (surp s322 jsd-kld-branch-skip-left) $skip-left-p $skip-left-t))
        (+ (exec (surp s322 jsd-kld-branch-skip-right) $skip-right-p $skip-right-t))))

(DEF jsd-kld-branch-use
    (, (jsd-kld-classified $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $lp $rp)
       (jsd-kld-left-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum true)
       (jsd-kld-right-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum true)
       (DEF jsd-kld-continue $continue-p $continue-t))
    (O
        (pure (jsd-kld-contribution $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $term) $term
            (f64_to_string (product_f64 (f64_from_string $lp) (log2_f64 (div_f64 (f64_from_string $lp) (f64_from_string $rp))))))
        (- (jsd-kld-left-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum true))
        (- (jsd-kld-right-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum true))
        (+ (exec (surp s323 jsd-kld-continue) $continue-p $continue-t))))

(DEF jsd-kld-branch-skip-left
    (, (jsd-kld-classified $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $lp $rp)
       (jsd-kld-left-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum false)
       (jsd-kld-right-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $right-pos)
       (DEF jsd-kld-continue $continue-p $continue-t))
    (O
        (+ (jsd-kld-contribution $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum 0.0))
        (- (jsd-kld-left-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum false))
        (- (jsd-kld-right-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $right-pos))
        (+ (exec (surp s323 jsd-kld-continue) $continue-p $continue-t))))

(DEF jsd-kld-branch-skip-right
    (, (jsd-kld-classified $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $lp $rp)
       (jsd-kld-left-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum true)
       (jsd-kld-right-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum false)
       (DEF jsd-kld-continue $continue-p $continue-t))
    (O
        (+ (jsd-kld-contribution $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum 0.0))
        (- (jsd-kld-left-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum true))
        (- (jsd-kld-right-positive $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum false))
        (+ (exec (surp s323 jsd-kld-continue) $continue-p $continue-t))))

(DEF jsd-kld-continue
    (, (jsd-kld-classified $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $lp $rp)
       (jsd-kld-contribution $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $term)
       (DEF jsd-kld-size $size-p $size-t))
    (O
        (pure (jsd-kld-acc $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $next-sum) $next-sum
            (f64_to_string (sum_f64 (f64_from_string $sum) (f64_from_string $term))))
        (- (jsd-kld-pending $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum))
        (- (jsd-kld-classified $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $lp $rp))
        (- (jsd-kld-contribution $left-cdf $right-cdf $left-rest $right-rest $left-head $right-head $sum $term))
        (+ (exec (surp s321 jsd-kld-size) $size-p $size-t))))

(DEF jsd-kld-final
    (, (jsd-kld-acc $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum)
       (jsd-kld-loop-state $left-cdf $right-cdf $left-rem $right-rem done))
    (O
        (- (jsd-kld-acc $left-cdf $right-cdf $left-rem $right-rem $last-left $last-right $sum))
        (- (jsd-kld-loop-state $left-cdf $right-cdf $left-rem $right-rem done))
        (+ (jsd-kld-of $left-cdf $right-cdf $sum))))

;; 4. do-jsd & jsd-surp-of
(exec (surp s298 do-jsd-default-request)
    (, (do-jsd-request $left-tv $right-tv)
       (jsd-default-bins $bins))
    (, (do-jsd-request $left-tv $right-tv $bins)))

(exec (surp s299 do-jsd-cdf-requests)
    (, (do-jsd-request $left-tv $right-tv $bins))
    (, (jsd-cdf-request $left-tv $bins)
       (jsd-cdf-request $right-tv $bins)))

(exec (surp s306 do-jsd-average-cdf-request)
    (, (do-jsd-request $left-tv $right-tv $bins)
       (jsd-cdf-of $left-tv $bins $left-cdf)
       (jsd-cdf-of $right-tv $bins $right-cdf))
    (, (jsd-average-cdf-request $left-cdf $right-cdf)))

(exec (surp s313 do-jsd-kld-requests)
    (, (do-jsd-request $left-tv $right-tv $bins)
       (jsd-cdf-of $left-tv $bins $left-cdf)
       (jsd-cdf-of $right-tv $bins $right-cdf)
       (jsd-average-cdf-of $left-cdf $right-cdf $middle-cdf))
    (, (jsd-kld-request $left-cdf $middle-cdf)
       (jsd-kld-request $right-cdf $middle-cdf)))

(exec (surp s325 do-jsd-final)
    (, (do-jsd-request $left-tv $right-tv $bins)
       (jsd-cdf-of $left-tv $bins $left-cdf)
       (jsd-cdf-of $right-tv $bins $right-cdf)
       (jsd-average-cdf-of $left-cdf $right-cdf $middle-cdf)
       (jsd-kld-of $left-cdf $middle-cdf $left-kld)
       (jsd-kld-of $right-cdf $middle-cdf $right-kld))
    (O
        (pure (jsd-divergence-of $left-tv $right-tv $div) $div
            (f64_to_string (div_f64 (sum_f64 (f64_from_string $left-kld) (f64_from_string $right-kld)) (f64_from_string 2.0))))
        (pure (do-jsd-of $left-tv $right-tv $bins $jsd) $jsd
            (f64_to_string (sqrt_f64 (div_f64 (sum_f64 (f64_from_string $left-kld) (f64_from_string $right-kld)) (f64_from_string 2.0)))))
        (pure (do-jsd-of $left-tv $right-tv $jsd) $jsd
            (f64_to_string (sqrt_f64 (div_f64 (sum_f64 (f64_from_string $left-kld) (f64_from_string $right-kld)) (f64_from_string 2.0)))))))

(exec (surp s297 jsd-surp-request)
    (, (emp-tv-of $pattern $emp-tv)
       (est-tv-of $pattern $est-tv))
    (, (do-jsd-request $emp-tv $est-tv)))

(exec (surp s326 jsd-surp-result)
    (, (emp-tv-of $pattern $emp-tv)
       (est-tv-of $pattern $est-tv)
       (do-jsd-of $emp-tv $est-tv $jsd))
    (, (jsd-surp-of $pattern $jsd)))
