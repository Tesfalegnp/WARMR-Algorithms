;; =============================================================================
;; src/compatibility/surp/mm2-truth-values.metta
;; =============================================================================
;; Purpose:
;;   MM2-compatible empirical and estimated truth values:
;;   - `EMPTV`: emp-tv-of $pattern (EMPTV $strength $confidence)
;;   - `block-tv-of`: per-block EMPTV
;;   - `beta-distribution`: TV <-> Beta(mean, variance) & mk-stv
;;   - `avrg-tv-of`: Beta-moment averaging over TV lists
;;   - `pro-tv-wout-joint-of`, `ji-tv-est-of`, `do-ji-tv-est-of`, `est-tv-of`
;; =============================================================================

(tv-default-k 800.0)
(tv-confidence-max 0.9999998)
(tv-prior-alpha 1.0)
(tv-prior-beta 1.0)

;; count_to_confidence & confidence_to_count
(exec (surp s130 count-confidence)
    (, (count-confidence-request $count)
       (tv-default-k $default-k))
    (O
        (pure
            (count-confidence-of $count $confidence)
            $confidence
            (f64_to_string
                (div_f64
                    (f64_from_string $count)
                    (sum_f64
                        (f64_from_string $count)
                        (f64_from_string $default-k)))))))

(exec (surp s182 confidence-count)
    (, (confidence-count-request $confidence)
       (tv-default-k $default-k)
       (tv-confidence-max $confidence-max))
    (O
        (pure
            (confidence-count-of $confidence $count)
            $count
            (f64_to_string
                (div_f64
                    (product_f64
                        (f64_from_string $default-k)
                        (min_f64
                            (f64_from_string $confidence)
                            (f64_from_string $confidence-max)))
                    (sub_f64
                        (f64_from_string 1.0)
                        (min_f64
                            (f64_from_string $confidence)
                            (f64_from_string $confidence-max))))))))

;; Empirical truth value (supports both standalone INPUT PATTERN and integrated isurp-pattern)
(exec (surp s150 emp-tv-pattern-size-raw)
    (, (INPUT PATTERN ($pattern $support)))
    (O
        (pure
            (emp-tv-pattern-size-of $pattern $size)
            $size
            (size-atom (cdr-atom (' $pattern))))))

(exec (surp s150 emp-tv-pattern-size-indexed)
    (, (isurp-pattern $pattern $support))
    (O
        (pure
            (emp-tv-pattern-size-of $pattern $size)
            $size
            (size-atom (' $pattern)))))

(exec (surp s151 emp-tv-universe)
    (, (INPUT DB-SIZE $db-size)
       (emp-tv-pattern-size-of $pattern $size))
    (O
        (pure
            (emp-prob-pbs-universe-count $pattern $universe-count)
            $universe-count
            (i64_to_string
                (pow_i64
                    (i64_from_string $db-size)
                    (i64_from_string $size))))))

(exec (surp s152 emp-tv-strength-raw)
    (, (INPUT PATTERN ($pattern $support))
       (emp-prob-pbs-universe-count $pattern $universe-count))
    (O
        (pure
            (emp-prob-pbs-of $pattern $strength)
            $strength
            (f64_to_string
                (div_f64
                    (f64_from_string $support)
                    (f64_from_string $universe-count))))))

(exec (surp s153 emp-tv-final)
    (, (emp-prob-pbs-of $pattern $strength)
       (emp-prob-pbs-universe-count $pattern $universe-count))
    (O
        (pure
            (emp-tv-of $pattern (EMPTV $strength $confidence))
            $confidence
            (f64_to_string
                (product_f64
                    (f64_from_string 0.1)
                    (div_f64
                        (f64_from_string $universe-count)
                        (sum_f64
                            (f64_from_string $universe-count)
                            (f64_from_string 800.0))))))))

;; Block empirical truth values
(exec (surp s162 block-tv-final)
    (, (pro-block-prob $pattern $partition $block $strength)
       (pro-block-universe-count $pattern $partition $block $universe-count))
    (O
        (pure
            (block-tv-of $pattern $partition $block (EMPTV $strength $confidence))
            $confidence
            (f64_to_string
                (product_f64
                    (f64_from_string 0.1)
                    (div_f64
                        (f64_from_string $universe-count)
                        (sum_f64
                            (f64_from_string $universe-count)
                            (f64_from_string 800.0))))))))

;; Beta distribution conversion (first pass + late pass)
(exec (surp s181 tv-beta-count-request-stv)
    (, (tv-beta-request (STV $strength $confidence)))
    (, (confidence-count-request $confidence)))

(exec (surp s181 tv-beta-count-request-emptv)
    (, (tv-beta-request (EMPTV $strength $confidence)))
    (, (confidence-count-request $confidence)))

(exec (surp s183 tv-beta-stv)
    (, (tv-beta-request (STV $strength $confidence))
       (confidence-count-of $confidence $count)
       (tv-prior-alpha $prior-alpha)
       (tv-prior-beta $prior-beta))
    (O
        (pure
            (tv-beta-alpha (STV $strength $confidence) $alpha)
            $alpha
            (f64_to_string
                (sum_f64
                    (f64_from_string $prior-alpha)
                    (product_f64 (f64_from_string $strength) (f64_from_string $count)))))
        (pure
            (tv-beta-beta (STV $strength $confidence) $beta)
            $beta
            (f64_to_string
                (sum_f64
                    (f64_from_string $prior-beta)
                    (sub_f64
                        (f64_from_string $count)
                        (product_f64 (f64_from_string $strength) (f64_from_string $count))))))))

(exec (surp s183 tv-beta-emptv)
    (, (tv-beta-request (EMPTV $strength $confidence))
       (confidence-count-of $confidence $count)
       (tv-prior-alpha $prior-alpha)
       (tv-prior-beta $prior-beta))
    (O
        (pure
            (tv-beta-alpha (EMPTV $strength $confidence) $alpha)
            $alpha
            (f64_to_string
                (sum_f64
                    (f64_from_string $prior-alpha)
                    (product_f64 (f64_from_string $strength) (f64_from_string $count)))))
        (pure
            (tv-beta-beta (EMPTV $strength $confidence) $beta)
            $beta
            (f64_to_string
                (sum_f64
                    (f64_from_string $prior-beta)
                    (sub_f64
                        (f64_from_string $count)
                        (product_f64 (f64_from_string $strength) (f64_from_string $count))))))))

(exec (surp s184 tv-beta-final)
    (, (tv-beta-alpha $tv $alpha)
       (tv-beta-beta $tv $beta))
    (O
        (pure
            (tv-beta-mean $tv $mean)
            $mean
            (f64_to_string
                (div_f64
                    (f64_from_string $alpha)
                    (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)))))
        (pure
            (tv-beta-variance $tv $variance)
            $variance
            (f64_to_string
                (div_f64
                    (product_f64 (f64_from_string $alpha) (f64_from_string $beta))
                    (product_f64
                        (product_f64
                            (sum_f64 (f64_from_string $alpha) (f64_from_string $beta))
                            (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)))
                        (sum_f64
                            (sum_f64 (f64_from_string $alpha) (f64_from_string $beta))
                            (f64_from_string 1.0))))))))

(exec (surp s184 tv-beta-assemble)
    (, (tv-beta-mean $tv $mean)
       (tv-beta-variance $tv $variance))
    (, (tv-beta-of $tv (Beta (mean $mean) (variance $variance)))))

;; Late beta pass for do-ji-tv-est
(exec (surp s203 tv-beta-count-request-stv-late)
    (, (tv-beta-request (STV $strength $confidence)))
    (, (confidence-count-request-late $confidence)))

(exec (surp s203 tv-beta-count-request-emptv-late)
    (, (tv-beta-request (EMPTV $strength $confidence)))
    (, (confidence-count-request-late $confidence)))

(exec (surp s204 confidence-count-late)
    (, (confidence-count-request-late $confidence)
       (tv-default-k $default-k)
       (tv-confidence-max $confidence-max))
    (O
        (pure
            (confidence-count-of-late $confidence $count)
            $count
            (f64_to_string
                (div_f64
                    (product_f64
                        (f64_from_string $default-k)
                        (min_f64 (f64_from_string $confidence) (f64_from_string $confidence-max)))
                    (sub_f64
                        (f64_from_string 1.0)
                        (min_f64 (f64_from_string $confidence) (f64_from_string $confidence-max))))))))

(exec (surp s205 tv-beta-stv-late)
    (, (tv-beta-request (STV $strength $confidence))
       (confidence-count-of-late $confidence $count)
       (tv-prior-alpha $prior-alpha)
       (tv-prior-beta $prior-beta))
    (O
        (pure
            (tv-beta-alpha-late (STV $strength $confidence) $alpha)
            $alpha
            (f64_to_string
                (sum_f64
                    (f64_from_string $prior-alpha)
                    (product_f64 (f64_from_string $strength) (f64_from_string $count)))))
        (pure
            (tv-beta-beta-late (STV $strength $confidence) $beta)
            $beta
            (f64_to_string
                (sum_f64
                    (f64_from_string $prior-beta)
                    (sub_f64
                        (f64_from_string $count)
                        (product_f64 (f64_from_string $strength) (f64_from_string $count))))))))

(exec (surp s205 tv-beta-emptv-late)
    (, (tv-beta-request (EMPTV $strength $confidence))
       (confidence-count-of-late $confidence $count)
       (tv-prior-alpha $prior-alpha)
       (tv-prior-beta $prior-beta))
    (O
        (pure
            (tv-beta-alpha-late (EMPTV $strength $confidence) $alpha)
            $alpha
            (f64_to_string
                (sum_f64
                    (f64_from_string $prior-alpha)
                    (product_f64 (f64_from_string $strength) (f64_from_string $count)))))
        (pure
            (tv-beta-beta-late (EMPTV $strength $confidence) $beta)
            $beta
            (f64_to_string
                (sum_f64
                    (f64_from_string $prior-beta)
                    (sub_f64
                        (f64_from_string $count)
                        (product_f64 (f64_from_string $strength) (f64_from_string $count))))))))

(exec (surp s206 tv-beta-final-late)
    (, (tv-beta-alpha-late $tv $alpha)
       (tv-beta-beta-late $tv $beta))
    (O
        (pure
            (tv-beta-mean-late $tv $mean)
            $mean
            (f64_to_string
                (div_f64
                    (f64_from_string $alpha)
                    (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)))))
        (pure
            (tv-beta-variance-late $tv $variance)
            $variance
            (f64_to_string
                (div_f64
                    (product_f64 (f64_from_string $alpha) (f64_from_string $beta))
                    (product_f64
                        (product_f64
                            (sum_f64 (f64_from_string $alpha) (f64_from_string $beta))
                            (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)))
                        (sum_f64
                            (sum_f64 (f64_from_string $alpha) (f64_from_string $beta))
                            (f64_from_string 1.0))))))))

(exec (surp s206 tv-beta-assemble-late)
    (, (tv-beta-mean-late $tv $mean)
       (tv-beta-variance-late $tv $variance))
    (, (tv-beta-of $tv (Beta (mean $mean) (variance $variance)))))

;; Average TV (first pass + late pass)
(DEF avrg-tv-start
    (, (avrg-tv-request $tv-list)
       (DEF avrg-tv-beta-step $beta-p $beta-t)
       (DEF avrg-tv-mean-step $mean-p $mean-t))
    (O
        (pure (avrg-tv-count-of $tv-list $count) $count (size-atom (' $tv-list)))
        (+ (avrg-tv-beta-walk $tv-list $tv-list))
        (+ (avrg-tv-mean-acc $tv-list $tv-list 0.0))
        (+ (exec (surp s175 avrg-tv-beta-step) $beta-p $beta-t))
        (+ (exec (surp s185 avrg-tv-mean-step) $mean-p $mean-t))))

(exec (surp s174 avrg-tv-start)
    (, (DEF avrg-tv-start $start-p $start-t))
    (O (+ (exec (surp s174 avrg-tv-start-run) $start-p $start-t))))

(DEF avrg-tv-beta-step
    (, (avrg-tv-beta-walk $tv-list $remaining)
       (DEF avrg-tv-beta-step $step-p $step-t))
    (O
        (pure (avrg-tv-beta-current $tv-list $tv) $tv (car-atom (' $remaining)))
        (pure (avrg-tv-beta-walk $tv-list $rest) $rest (cdr-atom (' $remaining)))
        (- (avrg-tv-beta-walk $tv-list $remaining))
        (+ (exec (surp s175 avrg-tv-beta-step) $step-p $step-t))))

(exec (surp s176 avrg-tv-beta-request)
    (, (avrg-tv-beta-current $tv-list $tv))
    (O (+ (tv-beta-request $tv)) (- (avrg-tv-beta-current $tv-list $tv))))

(DEF avrg-tv-mean-step
    (, (avrg-tv-mean-acc $tv-list $remaining $sum)
       (DEF avrg-tv-mean-resolve $resolve-p $resolve-t))
    (O
        (pure (avrg-tv-mean-current $tv-list $remaining $tv) $tv (car-atom (' $remaining)))
        (pure (avrg-tv-mean-rest $tv-list $remaining $rest) $rest (cdr-atom (' $remaining)))
        (- (avrg-tv-mean-acc $tv-list $remaining $sum))
        (+ (avrg-tv-mean-pending $tv-list $remaining $sum))
        (+ (exec (surp s186 avrg-tv-mean-resolve) $resolve-p $resolve-t))))

(DEF avrg-tv-mean-resolve
    (, (avrg-tv-mean-pending $tv-list $remaining $sum)
       (avrg-tv-mean-current $tv-list $remaining $tv)
       (avrg-tv-mean-rest $tv-list $remaining $rest)
       (tv-beta-of $tv (Beta (mean $mean) (variance $variance)))
       (DEF avrg-tv-mean-continue $continue-p $continue-t))
    (O
        (pure (avrg-tv-mean-next-sum $tv-list $rest $next-sum) $next-sum
            (f64_to_string (sum_f64 (f64_from_string $sum) (f64_from_string $mean))))
        (- (avrg-tv-mean-pending $tv-list $remaining $sum))
        (- (avrg-tv-mean-current $tv-list $remaining $tv))
        (- (avrg-tv-mean-rest $tv-list $remaining $rest))
        (+ (exec (surp s187 avrg-tv-mean-continue) $continue-p $continue-t))))

(DEF avrg-tv-mean-continue
    (, (avrg-tv-mean-next-sum $tv-list $rest $next-sum)
       (DEF avrg-tv-mean-step $step-p $step-t)
       (DEF avrg-tv-mean-final $final-p $final-t))
    (O
        (- (avrg-tv-mean-next-sum $tv-list $rest $next-sum))
        (+ (avrg-tv-mean-acc $tv-list $rest $next-sum))
        (+ (exec (surp s185 avrg-tv-mean-final) $final-p $final-t))
        (+ (exec (surp s186 avrg-tv-mean-step) $step-p $step-t))))

(DEF avrg-tv-mean-final
    (, (avrg-tv-mean-acc $tv-list () $sum)
       (avrg-tv-count-of $tv-list $count)
       (DEF avrg-tv-variance-start $variance-start-p $variance-start-t))
    (O
        (pure (avrg-tv-mean-of $tv-list $mean) $mean
            (f64_to_string (div_f64 (f64_from_string $sum) (f64_from_string $count))))
        (- (avrg-tv-mean-acc $tv-list () $sum))
        (+ (exec (surp s186 avrg-tv-variance-start) $variance-start-p $variance-start-t))))

(DEF avrg-tv-variance-start
    (, (avrg-tv-mean-of $tv-list $mean)
       (DEF avrg-tv-variance-step $variance-p $variance-t))
    (O
        (+ (avrg-tv-variance-acc $tv-list $tv-list $mean 0.0))
        (+ (exec (surp s186 avrg-tv-variance-step) $variance-p $variance-t))))

(DEF avrg-tv-variance-step
    (, (avrg-tv-variance-acc $tv-list $remaining $mean $sum)
       (DEF avrg-tv-variance-resolve $resolve-p $resolve-t))
    (O
        (pure (avrg-tv-variance-current $tv-list $remaining $tv) $tv (car-atom (' $remaining)))
        (pure (avrg-tv-variance-rest $tv-list $remaining $rest) $rest (cdr-atom (' $remaining)))
        (- (avrg-tv-variance-acc $tv-list $remaining $mean $sum))
        (+ (avrg-tv-variance-pending $tv-list $remaining $mean $sum))
        (+ (exec (surp s187 avrg-tv-variance-resolve) $resolve-p $resolve-t))))

(DEF avrg-tv-variance-resolve
    (, (avrg-tv-variance-pending $tv-list $remaining $mean $sum)
       (avrg-tv-variance-current $tv-list $remaining $tv)
       (avrg-tv-variance-rest $tv-list $remaining $rest)
       (tv-beta-of $tv (Beta (mean $tv-mean) (variance $tv-variance)))
       (DEF avrg-tv-variance-continue $continue-p $continue-t))
    (O
        (pure (avrg-tv-variance-next-sum $tv-list $rest $mean $next-sum) $next-sum
            (f64_to_string
                (sum_f64 (f64_from_string $sum)
                    (sum_f64 (f64_from_string $tv-variance)
                        (product_f64
                            (sub_f64 (f64_from_string $tv-mean) (f64_from_string $mean))
                            (sub_f64 (f64_from_string $tv-mean) (f64_from_string $mean)))))))
        (- (avrg-tv-variance-pending $tv-list $remaining $mean $sum))
        (- (avrg-tv-variance-current $tv-list $remaining $tv))
        (- (avrg-tv-variance-rest $tv-list $remaining $rest))
        (+ (exec (surp s188 avrg-tv-variance-continue) $continue-p $continue-t))))

(DEF avrg-tv-variance-continue
    (, (avrg-tv-variance-next-sum $tv-list $rest $mean $next-sum)
       (DEF avrg-tv-variance-step $step-p $step-t)
       (DEF avrg-tv-variance-final $final-p $final-t))
    (O
        (- (avrg-tv-variance-next-sum $tv-list $rest $mean $next-sum))
        (+ (avrg-tv-variance-acc $tv-list $rest $mean $next-sum))
        (+ (exec (surp s186 avrg-tv-variance-final) $final-p $final-t))
        (+ (exec (surp s187 avrg-tv-variance-step) $step-p $step-t))))

(DEF avrg-tv-variance-final
    (, (avrg-tv-variance-acc $tv-list () $mean $sum)
       (avrg-tv-count-of $tv-list $count)
       (DEF avrg-tv-stv-alpha-beta $stv-p $stv-t))
    (O
        (pure (avrg-tv-variance-of $tv-list $mean $variance) $variance
            (f64_to_string (div_f64 (f64_from_string $sum) (f64_from_string $count))))
        (- (avrg-tv-variance-acc $tv-list () $mean $sum))
        (+ (exec (surp s188 avrg-tv-stv-alpha-beta) $stv-p $stv-t))))

(DEF avrg-tv-stv-alpha-beta
    (, (avrg-tv-variance-of $tv-list $mean $variance)
       (DEF avrg-tv-stv-confidence $confidence-p $confidence-t))
    (O
        (pure (avrg-tv-stv-alpha $tv-list $mean $variance $alpha) $alpha
            (f64_to_string
                (product_f64 (f64_from_string $mean)
                    (sub_f64
                        (div_f64 (product_f64 (f64_from_string $mean) (sub_f64 (f64_from_string 1.0) (f64_from_string $mean)))
                            (f64_from_string $variance))
                        (f64_from_string 1.0)))))
        (pure (avrg-tv-stv-beta $tv-list $mean $variance $beta) $beta
            (f64_to_string
                (product_f64 (sub_f64 (f64_from_string 1.0) (f64_from_string $mean))
                    (sub_f64
                        (div_f64 (product_f64 (f64_from_string $mean) (sub_f64 (f64_from_string 1.0) (f64_from_string $mean)))
                            (f64_from_string $variance))
                        (f64_from_string 1.0)))))
        (+ (exec (surp s189 avrg-tv-stv-confidence) $confidence-p $confidence-t))))

(DEF avrg-tv-stv-confidence
    (, (avrg-tv-stv-alpha $tv-list $mean $variance $alpha)
       (avrg-tv-stv-beta $tv-list $mean $variance $beta)
       (DEF avrg-tv-stv-mode $mode-p $mode-t))
    (O
        (pure (avrg-tv-stv-confidence-of $tv-list $mean $variance $confidence) $confidence
            (f64_to_string
                (div_f64
                    (max_f64 (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (f64_from_string 2.0)) (f64_from_string 0.1))
                    (sum_f64 (max_f64 (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (f64_from_string 2.0)) (f64_from_string 0.1)) (f64_from_string 800.0)))))
        (+ (exec (surp s190 avrg-tv-stv-mode) $mode-p $mode-t))))

(DEF avrg-tv-stv-mode
    (, (avrg-tv-stv-alpha $tv-list $mean $variance $alpha)
       (avrg-tv-stv-beta $tv-list $mean $variance $beta)
       (DEF avrg-tv-final-normal $normal-p $normal-t)
       (DEF avrg-tv-final-edge-alpha $edge-alpha-p $edge-alpha-t)
       (DEF avrg-tv-final-edge-beta $edge-beta-p $edge-beta-t)
       (DEF avrg-tv-final-edge-both $edge-both-p $edge-both-t))
    (O
        (pure (avrg-tv-stv-alpha-gt-one $tv-list $mean $variance $ok-alpha) $ok-alpha (gt_f64 (f64_from_string $alpha) (f64_from_string 1.0)))
        (pure (avrg-tv-stv-beta-gt-one $tv-list $mean $variance $ok-beta) $ok-beta (gt_f64 (f64_from_string $beta) (f64_from_string 1.0)))
        (pure (avrg-tv-stv-normal-mode $tv-list $mean $variance $mode) $mode
            (f64_to_string (div_f64 (sub_f64 (f64_from_string $alpha) (f64_from_string 1.0)) (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (f64_from_string 2.0)))))
        (+ (exec (surp s191 avrg-tv-final-normal) $normal-p $normal-t))
        (+ (exec (surp s191 avrg-tv-final-edge-alpha) $edge-alpha-p $edge-alpha-t))
        (+ (exec (surp s191 avrg-tv-final-edge-beta) $edge-beta-p $edge-beta-t))
        (+ (exec (surp s191 avrg-tv-final-edge-both) $edge-both-p $edge-both-t))))

(DEF avrg-tv-final-normal
    (, (avrg-tv-stv-alpha-gt-one $tv-list $mean $variance true)
       (avrg-tv-stv-beta-gt-one $tv-list $mean $variance true)
       (avrg-tv-stv-normal-mode $tv-list $mean $variance $mode)
       (avrg-tv-stv-confidence-of $tv-list $mean $variance $confidence))
    (, (avrg-tv-of $tv-list (STV $mode $confidence))))

(DEF avrg-tv-final-edge-alpha
    (, (avrg-tv-stv-alpha-gt-one $tv-list $mean $variance false)
       (avrg-tv-stv-beta-gt-one $tv-list $mean $variance true)
       (avrg-tv-stv-confidence-of $tv-list $mean $variance $confidence))
    (, (avrg-tv-of $tv-list (STV 0 $confidence))))

(DEF avrg-tv-final-edge-beta
    (, (avrg-tv-stv-alpha-gt-one $tv-list $mean $variance true)
       (avrg-tv-stv-beta-gt-one $tv-list $mean $variance false)
       (avrg-tv-stv-confidence-of $tv-list $mean $variance $confidence))
    (, (avrg-tv-of $tv-list (STV 1 $confidence))))

(DEF avrg-tv-final-edge-both
    (, (avrg-tv-variance-of $tv-list $mean $variance)
       (avrg-tv-stv-alpha-gt-one $tv-list $mean $variance false)
       (avrg-tv-stv-beta-gt-one $tv-list $mean $variance false)
       (avrg-tv-stv-confidence-of $tv-list $mean $variance $confidence))
    (, (avrg-tv-of $tv-list (STV $mean $confidence))))

;; Late average pass for do-ji-tv-est
(exec (surp s200 avrg-tv-late-start)
    (, (avrg-tv-request $tv-list)
       (DEF avrg-tv-late-beta-step $beta-p $beta-t)
       (DEF avrg-tv-late-mean-step $mean-p $mean-t))
    (O
        (pure (avrg-tv-late-count-of $tv-list $count) $count (size-atom (' $tv-list)))
        (+ (avrg-tv-late-beta-walk $tv-list $tv-list))
        (+ (avrg-tv-late-mean-acc $tv-list $tv-list 0.0))
        (+ (exec (surp s201 avrg-tv-late-beta-step) $beta-p $beta-t))
        (+ (exec (surp s207 avrg-tv-late-mean-step) $mean-p $mean-t))))

(DEF avrg-tv-late-beta-step
    (, (avrg-tv-late-beta-walk $tv-list $remaining)
       (DEF avrg-tv-late-beta-step $step-p $step-t))
    (O
        (pure (avrg-tv-late-beta-current $tv-list $tv) $tv (car-atom (' $remaining)))
        (pure (avrg-tv-late-beta-walk $tv-list $rest) $rest (cdr-atom (' $remaining)))
        (- (avrg-tv-late-beta-walk $tv-list $remaining))
        (+ (exec (surp s201 avrg-tv-late-beta-step) $step-p $step-t))))

(exec (surp s202 avrg-tv-late-beta-request)
    (, (avrg-tv-late-beta-current $tv-list $tv))
    (O (+ (tv-beta-request $tv)) (- (avrg-tv-late-beta-current $tv-list $tv))))

(DEF avrg-tv-late-mean-step
    (, (avrg-tv-late-mean-acc $tv-list $remaining $sum)
       (DEF avrg-tv-late-mean-resolve $resolve-p $resolve-t))
    (O
        (pure (avrg-tv-late-mean-current $tv-list $remaining $tv) $tv (car-atom (' $remaining)))
        (pure (avrg-tv-late-mean-rest $tv-list $remaining $rest) $rest (cdr-atom (' $remaining)))
        (- (avrg-tv-late-mean-acc $tv-list $remaining $sum))
        (+ (avrg-tv-late-mean-pending $tv-list $remaining $sum))
        (+ (exec (surp s208 avrg-tv-late-mean-resolve) $resolve-p $resolve-t))))

(DEF avrg-tv-late-mean-resolve
    (, (avrg-tv-late-mean-pending $tv-list $remaining $sum)
       (avrg-tv-late-mean-current $tv-list $remaining $tv)
       (avrg-tv-late-mean-rest $tv-list $remaining $rest)
       (tv-beta-of $tv (Beta (mean $mean) (variance $variance)))
       (DEF avrg-tv-late-mean-continue $continue-p $continue-t))
    (O
        (pure (avrg-tv-late-mean-next-sum $tv-list $rest $next-sum) $next-sum
            (f64_to_string (sum_f64 (f64_from_string $sum) (f64_from_string $mean))))
        (- (avrg-tv-late-mean-pending $tv-list $remaining $sum))
        (- (avrg-tv-late-mean-current $tv-list $remaining $tv))
        (- (avrg-tv-late-mean-rest $tv-list $remaining $rest))
        (+ (exec (surp s209 avrg-tv-late-mean-continue) $continue-p $continue-t))))

(DEF avrg-tv-late-mean-continue
    (, (avrg-tv-late-mean-next-sum $tv-list $rest $next-sum)
       (DEF avrg-tv-late-mean-step $step-p $step-t)
       (DEF avrg-tv-late-mean-final $final-p $final-t))
    (O
        (- (avrg-tv-late-mean-next-sum $tv-list $rest $next-sum))
        (+ (avrg-tv-late-mean-acc $tv-list $rest $next-sum))
        (+ (exec (surp s207 avrg-tv-late-mean-final) $final-p $final-t))
        (+ (exec (surp s208 avrg-tv-late-mean-step) $step-p $step-t))))

(DEF avrg-tv-late-mean-final
    (, (avrg-tv-late-mean-acc $tv-list () $sum)
       (avrg-tv-late-count-of $tv-list $count)
       (DEF avrg-tv-late-variance-start $variance-start-p $variance-start-t))
    (O
        (pure (avrg-tv-late-mean-of $tv-list $mean) $mean
            (f64_to_string (div_f64 (f64_from_string $sum) (f64_from_string $count))))
        (- (avrg-tv-late-mean-acc $tv-list () $sum))
        (+ (exec (surp s210 avrg-tv-late-variance-start) $variance-start-p $variance-start-t))))

(DEF avrg-tv-late-variance-start
    (, (avrg-tv-late-mean-of $tv-list $mean)
       (DEF avrg-tv-late-variance-step $variance-p $variance-t))
    (O
        (+ (avrg-tv-late-variance-acc $tv-list $tv-list $mean 0.0))
        (+ (exec (surp s211 avrg-tv-late-variance-step) $variance-p $variance-t))))

(DEF avrg-tv-late-variance-step
    (, (avrg-tv-late-variance-acc $tv-list $remaining $mean $sum)
       (DEF avrg-tv-late-variance-resolve $resolve-p $resolve-t))
    (O
        (pure (avrg-tv-late-variance-current $tv-list $remaining $tv) $tv (car-atom (' $remaining)))
        (pure (avrg-tv-late-variance-rest $tv-list $remaining $rest) $rest (cdr-atom (' $remaining)))
        (- (avrg-tv-late-variance-acc $tv-list $remaining $mean $sum))
        (+ (avrg-tv-late-variance-pending $tv-list $remaining $mean $sum))
        (+ (exec (surp s212 avrg-tv-late-variance-resolve) $resolve-p $resolve-t))))

(DEF avrg-tv-late-variance-resolve
    (, (avrg-tv-late-variance-pending $tv-list $remaining $mean $sum)
       (avrg-tv-late-variance-current $tv-list $remaining $tv)
       (avrg-tv-late-variance-rest $tv-list $remaining $rest)
       (tv-beta-of $tv (Beta (mean $tv-mean) (variance $tv-variance)))
       (DEF avrg-tv-late-variance-continue $continue-p $continue-t))
    (O
        (pure (avrg-tv-late-variance-next-sum $tv-list $rest $mean $next-sum) $next-sum
            (f64_to_string
                (sum_f64 (f64_from_string $sum)
                    (sum_f64 (f64_from_string $tv-variance)
                        (product_f64
                            (sub_f64 (f64_from_string $tv-mean) (f64_from_string $mean))
                            (sub_f64 (f64_from_string $tv-mean) (f64_from_string $mean)))))))
        (- (avrg-tv-late-variance-pending $tv-list $remaining $mean $sum))
        (- (avrg-tv-late-variance-current $tv-list $remaining $tv))
        (- (avrg-tv-late-variance-rest $tv-list $remaining $rest))
        (+ (exec (surp s213 avrg-tv-late-variance-continue) $continue-p $continue-t))))

(DEF avrg-tv-late-variance-continue
    (, (avrg-tv-late-variance-next-sum $tv-list $rest $mean $next-sum)
       (DEF avrg-tv-late-variance-step $step-p $step-t)
       (DEF avrg-tv-late-variance-final $final-p $final-t))
    (O
        (- (avrg-tv-late-variance-next-sum $tv-list $rest $mean $next-sum))
        (+ (avrg-tv-late-variance-acc $tv-list $rest $mean $next-sum))
        (+ (exec (surp s211 avrg-tv-late-variance-final) $final-p $final-t))
        (+ (exec (surp s212 avrg-tv-late-variance-step) $step-p $step-t))))

(DEF avrg-tv-late-variance-final
    (, (avrg-tv-late-variance-acc $tv-list () $mean $sum)
       (avrg-tv-late-count-of $tv-list $count)
       (DEF avrg-tv-late-stv-alpha-beta $stv-p $stv-t))
    (O
        (pure (avrg-tv-late-variance-of $tv-list $mean $variance) $variance
            (f64_to_string (div_f64 (f64_from_string $sum) (f64_from_string $count))))
        (- (avrg-tv-late-variance-acc $tv-list () $mean $sum))
        (+ (exec (surp s214 avrg-tv-late-stv-alpha-beta) $stv-p $stv-t))))

(DEF avrg-tv-late-stv-alpha-beta
    (, (avrg-tv-late-variance-of $tv-list $mean $variance)
       (DEF avrg-tv-late-stv-confidence $confidence-p $confidence-t))
    (O
        (pure (avrg-tv-late-stv-alpha $tv-list $mean $variance $alpha) $alpha
            (f64_to_string
                (product_f64 (f64_from_string $mean)
                    (sub_f64
                        (div_f64 (product_f64 (f64_from_string $mean) (sub_f64 (f64_from_string 1.0) (f64_from_string $mean)))
                            (f64_from_string $variance))
                        (f64_from_string 1.0)))))
        (pure (avrg-tv-late-stv-beta $tv-list $mean $variance $beta) $beta
            (f64_to_string
                (product_f64 (sub_f64 (f64_from_string 1.0) (f64_from_string $mean))
                    (sub_f64
                        (div_f64 (product_f64 (f64_from_string $mean) (sub_f64 (f64_from_string 1.0) (f64_from_string $mean)))
                            (f64_from_string $variance))
                        (f64_from_string 1.0)))))
        (+ (exec (surp s215 avrg-tv-late-stv-confidence) $confidence-p $confidence-t))))

(DEF avrg-tv-late-stv-confidence
    (, (avrg-tv-late-stv-alpha $tv-list $mean $variance $alpha)
       (avrg-tv-late-stv-beta $tv-list $mean $variance $beta)
       (DEF avrg-tv-late-stv-mode $mode-p $mode-t))
    (O
        (pure (avrg-tv-late-stv-confidence-of $tv-list $mean $variance $confidence) $confidence
            (f64_to_string
                (div_f64
                    (max_f64 (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (f64_from_string 2.0)) (f64_from_string 0.1))
                    (sum_f64 (max_f64 (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (f64_from_string 2.0)) (f64_from_string 0.1)) (f64_from_string 800.0)))))
        (+ (exec (surp s216 avrg-tv-late-stv-mode) $mode-p $mode-t))))

(DEF avrg-tv-late-stv-mode
    (, (avrg-tv-late-stv-alpha $tv-list $mean $variance $alpha)
       (avrg-tv-late-stv-beta $tv-list $mean $variance $beta)
       (DEF avrg-tv-late-final-normal $normal-p $normal-t)
       (DEF avrg-tv-late-final-edge-alpha $edge-alpha-p $edge-alpha-t)
       (DEF avrg-tv-late-final-edge-beta $edge-beta-p $edge-beta-t)
       (DEF avrg-tv-late-final-edge-both $edge-both-p $edge-both-t))
    (O
        (pure (avrg-tv-late-stv-alpha-gt-one $tv-list $mean $variance $ok-alpha) $ok-alpha (gt_f64 (f64_from_string $alpha) (f64_from_string 1.0)))
        (pure (avrg-tv-late-stv-beta-gt-one $tv-list $mean $variance $ok-beta) $ok-beta (gt_f64 (f64_from_string $beta) (f64_from_string 1.0)))
        (pure (avrg-tv-late-stv-normal-mode $tv-list $mean $variance $mode) $mode
            (f64_to_string (div_f64 (sub_f64 (f64_from_string $alpha) (f64_from_string 1.0)) (sub_f64 (sum_f64 (f64_from_string $alpha) (f64_from_string $beta)) (f64_from_string 2.0)))))
        (+ (exec (surp s217 avrg-tv-late-final-normal) $normal-p $normal-t))
        (+ (exec (surp s217 avrg-tv-late-final-edge-alpha) $edge-alpha-p $edge-alpha-t))
        (+ (exec (surp s217 avrg-tv-late-final-edge-beta) $edge-beta-p $edge-beta-t))
        (+ (exec (surp s217 avrg-tv-late-final-edge-both) $edge-both-p $edge-both-t))))

(DEF avrg-tv-late-final-normal
    (, (avrg-tv-late-stv-alpha-gt-one $tv-list $mean $variance true)
       (avrg-tv-late-stv-beta-gt-one $tv-list $mean $variance true)
       (avrg-tv-late-stv-normal-mode $tv-list $mean $variance $mode)
       (avrg-tv-late-stv-confidence-of $tv-list $mean $variance $confidence))
    (, (avrg-tv-of $tv-list (STV $mode $confidence))))

(DEF avrg-tv-late-final-edge-alpha
    (, (avrg-tv-late-stv-alpha-gt-one $tv-list $mean $variance false)
       (avrg-tv-late-stv-beta-gt-one $tv-list $mean $variance true)
       (avrg-tv-late-stv-confidence-of $tv-list $mean $variance $confidence))
    (, (avrg-tv-of $tv-list (STV 0 $confidence))))

(DEF avrg-tv-late-final-edge-beta
    (, (avrg-tv-late-stv-alpha-gt-one $tv-list $mean $variance true)
       (avrg-tv-late-stv-beta-gt-one $tv-list $mean $variance false)
       (avrg-tv-late-stv-confidence-of $tv-list $mean $variance $confidence))
    (, (avrg-tv-of $tv-list (STV 1 $confidence))))

(DEF avrg-tv-late-final-edge-both
    (, (avrg-tv-late-variance-of $tv-list $mean $variance)
       (avrg-tv-late-stv-alpha-gt-one $tv-list $mean $variance false)
       (avrg-tv-late-stv-beta-gt-one $tv-list $mean $variance false)
       (avrg-tv-late-stv-confidence-of $tv-list $mean $variance $confidence))
    (, (avrg-tv-of $tv-list (STV $mean $confidence))))

;; pro-tv-wout-joint, ji-tv-est, do-ji-tv-est, est-tv
(exec (surp s170 pro-tv-start)
    (, (partition $pattern $partition)
       (DEF pro-tv-step $step-p $step-t))
    (O
        (+ (pro-tv-acc $pattern $partition $partition ()))
        (+ (exec (surp s171 pro-tv-step) $step-p $step-t))))

(DEF pro-tv-step
    (, (pro-tv-acc $pattern $partition $remaining $tv-list)
       (DEF pro-tv-resolve $resolve-p $resolve-t))
    (O
        (pure (pro-tv-current $pattern $partition $remaining $block) $block (car-atom (' $remaining)))
        (pure (pro-tv-rest $pattern $partition $remaining $rest) $rest (cdr-atom (' $remaining)))
        (- (pro-tv-acc $pattern $partition $remaining $tv-list))
        (+ (pro-tv-pending $pattern $partition $remaining $tv-list))
        (+ (exec (surp s172 pro-tv-resolve) $resolve-p $resolve-t))))

(DEF pro-tv-resolve
    (, (pro-tv-pending $pattern $partition $remaining $tv-list)
       (pro-tv-current $pattern $partition $remaining $block)
       (pro-tv-rest $pattern $partition $remaining $rest)
       (block-tv-of $pattern $partition $block $tv)
       (DEF pro-tv-step $step-p $step-t)
       (DEF pro-tv-final $final-p $final-t))
    (O
        (pure (pro-tv-acc $pattern $partition $rest $new-tv-list) $new-tv-list (append (' ($tv-list ($tv)))))
        (- (pro-tv-pending $pattern $partition $remaining $tv-list))
        (- (pro-tv-current $pattern $partition $remaining $block))
        (- (pro-tv-rest $pattern $partition $remaining $rest))
        (+ (exec (surp s170 pro-tv-final) $final-p $final-t))
        (+ (exec (surp s171 pro-tv-step) $step-p $step-t))))

(DEF pro-tv-final
    (, (pro-tv-acc $pattern $partition () $tv-list))
    (O
        (- (pro-tv-acc $pattern $partition () $tv-list))
        (+ (pro-tv-request $pattern $partition $tv-list))
        (+ (avrg-tv-request $tv-list))))

(exec (surp s193 pro-tv-assemble)
    (, (pro-tv-request $pattern $partition $tv-list)
       (avrg-tv-of $tv-list $stv))
    (, (pro-tv-wout-joint-of $pattern $partition $stv)))

(exec (surp s195 ji-tv-est)
    (, (pro-tv-wout-joint-of $pattern $partition (STV $strength $confidence))
       (eq-prob-of $pattern $partition $eq-prob))
    (O
        (pure (ji-tv-est-strength $pattern $partition $out-strength) $out-strength
            (f64_to_string (product_f64 (f64_from_string $strength) (f64_from_string $eq-prob))))
        (pure (ji-tv-est-confidence $pattern $partition $out-confidence) $out-confidence
            (f64_to_string (product_f64 (f64_from_string $confidence) (f64_from_string 0.1))))))

(exec (surp s195 ji-tv-est-assemble)
    (, (ji-tv-est-strength $pattern $partition $strength)
       (ji-tv-est-confidence $pattern $partition $confidence))
    (, (ji-tv-est-of $pattern $partition (STV $strength $confidence))))

(exec (surp s196 do-ji-tv-start-empty)
    (, (do-ji-tv-est-request $pattern ()))
    (, (do-ji-tv-est-list-of $pattern () ())
       (do-ji-tv-est-of $pattern () ())))

(exec (surp s196 do-ji-tv-start)
    (, (do-ji-tv-est-request $pattern $partitions)
       (DEF do-ji-tv-step $step-p $step-t))
    (O
        (+ (do-ji-tv-acc $pattern $partitions $partitions ()))
        (+ (exec (surp s197 do-ji-tv-step) $step-p $step-t))))

(DEF do-ji-tv-step
    (, (do-ji-tv-acc $pattern $partitions $remaining $tv-list)
       (DEF do-ji-tv-resolve $resolve-p $resolve-t))
    (O
        (pure (do-ji-tv-current $pattern $partitions $remaining $partition) $partition (car-atom (' $remaining)))
        (pure (do-ji-tv-rest $pattern $partitions $remaining $rest) $rest (cdr-atom (' $remaining)))
        (- (do-ji-tv-acc $pattern $partitions $remaining $tv-list))
        (+ (do-ji-tv-pending $pattern $partitions $remaining $tv-list))
        (+ (exec (surp s198 do-ji-tv-resolve) $resolve-p $resolve-t))))

(DEF do-ji-tv-resolve
    (, (do-ji-tv-pending $pattern $partitions $remaining $tv-list)
       (do-ji-tv-current $pattern $partitions $remaining $partition)
       (do-ji-tv-rest $pattern $partitions $remaining $rest)
       (ji-tv-est-of $pattern $partition $tv)
       (DEF do-ji-tv-step $step-p $step-t)
       (DEF do-ji-tv-final-request $final-p $final-t))
    (O
        (pure (do-ji-tv-acc $pattern $partitions $rest $new-tv-list) $new-tv-list (append (' ($tv-list ($tv)))))
        (- (do-ji-tv-pending $pattern $partitions $remaining $tv-list))
        (- (do-ji-tv-current $pattern $partitions $remaining $partition))
        (- (do-ji-tv-rest $pattern $partitions $remaining $rest))
        (+ (exec (surp s196 do-ji-tv-final-request) $final-p $final-t))
        (+ (exec (surp s197 do-ji-tv-step) $step-p $step-t))))

(DEF do-ji-tv-final-request
    (, (do-ji-tv-acc $pattern $partitions () $tv-list))
    (O
        (- (do-ji-tv-acc $pattern $partitions () $tv-list))
        (+ (do-ji-tv-est-list-of $pattern $partitions $tv-list))
        (+ (avrg-tv-request $tv-list))))

(exec (surp s230 do-ji-tv-final)
    (, (do-ji-tv-est-list-of $pattern $partitions $tv-list)
       (avrg-tv-of $tv-list $stv))
    (, (do-ji-tv-est-of $pattern $partitions $stv)))

(exec (surp s125 est-tv-request)
    (, (isurp-pattern $pattern $support)
       (ji-prob-partitions-of $pattern $partitions))
    (, (do-ji-tv-est-request $pattern $partitions)
       (est-tv-request $pattern $partitions)))

(exec (surp s240 est-tv-final)
    (, (est-tv-request $pattern $partitions)
       (do-ji-tv-est-of $pattern $partitions $stv))
    (, (est-tv-of $pattern $stv)))
