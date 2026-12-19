;; =============================================================================
;; src/compatibility/surp/mm2-isurp.metta
;; =============================================================================
;; Purpose:
;;   Modular ISurp (`isurp`) compatible with Pattern Miner MM2:
;;   1. Partition generation (`bootstrap-partitions`)
;;   2. Block support via `support-gate` (`cached` / `uncached`)
;;   3. Independent block probability product (`pro-prob-wout-joint`)
;;   4. Joint-variable equality correction (`eq-prob`)
;;   5. Joint-independent probability estimate (`ji-prob-est`, `do-ji-prob`)
;;   6. Empirical probability (`emp-prob-pbs`)
;;   7. Interval [emin, emax], distance, and normalization (`isurp-of`)
;; =============================================================================

;; 1. Partition generation
(exec (surp s031 generate-partitions)
    (, (indexed-pattern $pattern))
    (O
        (pure
            (partitions-of $pattern $indexed-partition)
            $indexed-partition
            (partitions (' $pattern)))
        (pure
            (ji-prob-partitions-of $pattern $indexed-partition)
            $indexed-partition
            (partitions (' $pattern)))
        (pure
            (do-ji-prob-request $pattern $indexed-partition)
            $indexed-partition
            (partitions (' $pattern)))))

(exec (surp s032 partition-iterator)
    (, (partitions-of $pattern $indexed-partition)
       (exec (surp s032 partition-iterator) $src $sink))
    (O
        (pure
            (partition $pattern $car)
            $car
            (car-atom (' $indexed-partition)))
        (pure
            (partitions-of $pattern $cdr)
            $cdr
            (cdr-atom (' $indexed-partition)))
        (- (partitions-of $pattern $indexed-partition))
        (+ (exec (surp s032 partition-iterator) $src $sink))))

(exec (surp s033 copy-partition)
    (, (partition $pattern $partition))
    (, (copy-of-partition $pattern $partition $partition)))

(exec (surp s034 block-iterator)
    (, (copy-of-partition $pattern $partition $partition-copy)
       (exec (surp s034 block-iterator) $src $sink))
    (O
        (pure
            (block $pattern $partition $block)
            $block
            (car-atom (' $partition-copy)))
        (pure
            (copy-of-partition $pattern $partition $cdr)
            $cdr
            (cdr-atom (' $partition-copy)))
        (- (copy-of-partition $pattern $partition $partition-copy))
        (+ (exec (surp s034 block-iterator) $src $sink))))

;; 2. Block support via shared support-gate
(exec (surp s040 block-support-request)
    (, (isurp-pattern $pattern $pattern-support)
       (block $pattern $partition $indexed-block))
    (, (block-support-gate-request $pattern $partition $indexed-block)))

(exec (surp s041 block-support-gate)
    (, (block-support-gate-request $pattern $partition $indexed-block)
       (INPUT SUPPORT-MODE $support-mode)
       ((support-gate
          $support-mode
          (block-support-gate-request $pattern $partition $indexed-block)
          ($pattern $partition)
          $indexed-block
          (surp s042 block-support-cache-hit)
          (surp s043 count-block-support)
          (surp s044 deliver-block-support)
          -> block-support-result)
        $gate-p $gate-t))
    (O
        (+ (exec (surp s041 run-block-support-gate) $gate-p $gate-t))))

(exec (surp s045 block-support-result)
    (, (block-support-result ($pattern $partition) $indexed-block $support))
    (, (block-support $pattern $partition $indexed-block $support)))

;; 3. Joint-variable equality correction (eq-prob)
(exec (surp s050 eq-copy-block)
    (, (block $pattern $partition $block))
    (, (eq-copy-block $pattern $partition $block $block)))

(exec (surp s052 eq-block-iterator)
    (, (eq-copy-block $pattern $partition $block $copy)
       (exec (surp s052 eq-block-iterator) $src $sink))
    (O
        (pure
            (eq-block-clause $pattern $partition $block $clause)
            $clause
            (car-atom (' $copy)))
        (pure
            (eq-copy-block $pattern $partition $block $tail)
            $tail
            (cdr-atom (' $copy)))
        (- (eq-copy-block $pattern $partition $block $copy))
        (+ (exec (surp s052 eq-block-iterator) $src $sink))))

(exec (surp s053 eq-clause-args-start)
    (, (eq-block-clause $pattern $partition $block $clause))
    (O
        (pure
            (eq-clause-args $pattern $partition $block $clause $args)
            $args
            (cdr-atom (' $clause)))))

(exec (surp s054 eq-clause-args-walk)
    (, (eq-clause-args $pattern $partition $block $clause $remaining)
       (exec (surp s054 eq-clause-args-walk) $src $sink))
    (O
        (pure
            (eq-clause-arg $pattern $partition $block $clause $arg)
            $arg
            (car-atom (' $remaining)))
        (pure
            (eq-clause-args $pattern $partition $block $clause $rest)
            $rest
            (cdr-atom (' $remaining)))
        (- (eq-clause-args $pattern $partition $block $clause $remaining))
        (+ (exec (surp s054 eq-clause-args-walk) $src $sink))))

(exec (surp s055 eq-clause-arg-vars)
    (, (eq-clause-arg $pattern $partition $block $clause $arg))
    (O
        (pure
            (eq-clause-arg-vars $pattern $partition $block $clause $arg $vars)
            $vars
            (indexed_vars_in_expr (' $arg)))))

(exec (surp s056 eq-clause-arg-vars-walk)
    (, (eq-clause-arg-vars $pattern $partition $block $clause $arg $remaining)
       (exec (surp s056 eq-clause-arg-vars-walk) $src $sink))
    (O
        (pure
            (eq-block-has-var $pattern $partition $block $var)
            $var
            (car-atom (' $remaining)))
        (pure
            (eq-clause-arg-vars $pattern $partition $block $clause $arg $rest)
            $rest
            (cdr-atom (' $remaining)))
        (- (eq-clause-arg-vars $pattern $partition $block $clause $arg $remaining))
        (+ (exec (surp s056 eq-clause-arg-vars-walk) $src $sink))))

(exec (surp s062 eq-var-block-count)
    (, (eq-block-has-var $pattern $partition $block $var))
    (O
        (count
            (eq-var-block-count $pattern $partition $var $count)
            $count
            $block)))

(exec (surp s080 eq-var-block-joint-check)
    (, (eq-var-block-count $pattern $partition $var $count))
    (O
        (pure
            (eq-var-block-is-joint $pattern $partition $var $count $is-joint)
            $is-joint
            (ge_i32
                (i32_from_string $count)
                (i32_from_string 2)))))

(exec (surp s081 eq-joint-var-from-count)
    (, (eq-var-block-is-joint $pattern $partition $var $count true))
    (, (eq-joint-var $pattern $partition $var)))

(exec (surp s081 eq-any-var-from-count)
    (, (eq-var-block-count $pattern $partition $var $count))
    (, (eq-any-var $pattern $partition $var)))

(exec (surp s081 eq-non-joint-var-from-count)
    (, (eq-var-block-is-joint $pattern $partition $var $count false))
    (, (eq-non-joint-var $pattern $partition $var)))

(exec (surp s086 eq-joint-block-pair)
    (, (eq-joint-var $pattern $partition $var)
       (eq-block-has-var $pattern $partition $block $var))
    (, (eq-joint-block-pair $pattern $partition $var $block)))

(exec (surp s087 eq-joint-block-pair-count)
    (, (partition $pattern $partition)
       (exec (surp s087 eq-joint-block-pair-count) $src $sink))
    (,
        (exec (surp s087 eq-joint-block-pair-count)
            (, (eq-joint-block-pair $pattern $partition $var $block))
            (O
                (count
                    (eq-joint-block-pair-count $pattern $partition $count)
                    $count
                    ($var $block))))))

(exec (surp s087 eq-joint-var-count)
    (, (partition $pattern $partition)
       (exec (surp s087 eq-joint-var-count) $src $sink))
    (,
        (exec (surp s087 eq-joint-var-count)
            (, (eq-joint-var $pattern $partition $var))
            (O
                (count
                    (eq-joint-var-count $pattern $partition $count)
                    $count
                    $var)))))

(exec (surp s087 eq-any-var-count)
    (, (partition $pattern $partition)
       (exec (surp s087 eq-any-var-count) $src $sink))
    (,
        (exec (surp s087 eq-any-var-count)
            (, (eq-any-var $pattern $partition $var))
            (O
                (count
                    (eq-any-var-count $pattern $partition $count)
                    $count
                    $var)))))

(exec (surp s087 eq-non-joint-var-count)
    (, (partition $pattern $partition)
       (exec (surp s087 eq-non-joint-var-count) $src $sink))
    (,
        (exec (surp s087 eq-non-joint-var-count)
            (, (eq-non-joint-var $pattern $partition $var))
            (O
                (count
                    (eq-non-joint-var-count $pattern $partition $count)
                    $count
                    $var)))))

(exec (surp s088 eq-no-joint-check)
    (, (eq-any-var-count $pattern $partition $any-count)
       (eq-non-joint-var-count $pattern $partition $non-joint-count))
    (O
        (pure
            (eq-no-joint? $pattern $partition $is-no-joint)
            $is-no-joint
            (eq_i32
                (i32_from_string $any-count)
                (i32_from_string $non-joint-count)))))

(exec (surp s088 eq-prob-from-counts)
    (, (eq-joint-block-pair-count $pattern $partition $pair-count)
       (eq-joint-var-count $pattern $partition $var-count)
       (INPUT DB-SIZE $db-size))
    (O
        (pure
            (eq-prob-of $pattern $partition $prob)
            $prob
            (f64_to_string
                (div_f64
                    (f64_from_string 1.0)
                    (f64_from_string
                        (i64_to_string
                            (pow_i64
                                (i64_from_string $db-size)
                                (sub_i64
                                    (i64_from_string $pair-count)
                                    (i64_from_string $var-count))))))))))

(exec (surp s089 eq-prob-no-joint)
    (, (partition $pattern $partition)
       (eq-no-joint? $pattern $partition true))
    (, (eq-prob-of $pattern $partition 1.0)))

;; 4. Independent block probability product (pro-prob-wout-joint)
(exec (surp s080 pro-block-universe)
    (, (INPUT DB-SIZE $db-size)
       (block-support $pattern $partition $block $support))
    (O
        (pure
            (pro-block-universe-count $pattern $partition $block $universe-count)
            $universe-count
            (i64_to_string
                (pow_i64
                    (i64_from_string $db-size)
                    (i64_from_string
                        (size-atom (' $block))))))))

(exec (surp s081 pro-block-prob)
    (, (block-support $pattern $partition $block $support)
       (pro-block-universe-count $pattern $partition $block $universe-count))
    (O
        (pure
            (pro-block-prob $pattern $partition $block $prob)
            $prob
            (f64_to_string
                (div_f64
                    (f64_from_string $support)
                    (f64_from_string $universe-count))))))

(exec (surp s082 pro-partition-start)
    (, (partition $pattern $partition)
       (DEF pro-partition-step $step-p $step-t))
    (O
        (+ (pro-partition-acc $pattern $partition $partition 1.0))
        (+ (exec (surp s083 pro-partition-step) $step-p $step-t))))

(DEF pro-partition-step
    (, (pro-partition-acc $pattern $partition $remaining $acc)
       (DEF pro-partition-resolve $resolve-p $resolve-t))
    (O
        (pure
            (pro-partition-current $pattern $partition $remaining $block)
            $block
            (car-atom (' $remaining)))
        (pure
            (pro-partition-rest $pattern $partition $remaining $rest)
            $rest
            (cdr-atom (' $remaining)))
        (- (pro-partition-acc $pattern $partition $remaining $acc))
        (+ (pro-partition-pending $pattern $partition $remaining $acc))
        (+ (exec (surp s084 pro-partition-resolve) $resolve-p $resolve-t))))

(DEF pro-partition-resolve
    (, (pro-partition-pending $pattern $partition $remaining $acc)
       (pro-partition-current $pattern $partition $remaining $block)
       (pro-partition-rest $pattern $partition $remaining $rest)
       (pro-block-prob $pattern $partition $block $block-prob)
       (DEF pro-partition-step $step-p $step-t)
       (DEF pro-partition-final $final-p $final-t))
    (O
        (pure
            (pro-partition-acc $pattern $partition $rest $new-acc)
            $new-acc
            (f64_to_string
                (product_f64
                    (f64_from_string $acc)
                    (f64_from_string $block-prob))))
        (- (pro-partition-pending $pattern $partition $remaining $acc))
        (- (pro-partition-current $pattern $partition $remaining $block))
        (- (pro-partition-rest $pattern $partition $remaining $rest))
        (+ (exec (surp s082 pro-partition-final) $final-p $final-t))
        (+ (exec (surp s083 pro-partition-step) $step-p $step-t))))

(DEF pro-partition-final
    (, (pro-partition-acc $pattern $partition () $prob))
    (O
        (- (pro-partition-acc $pattern $partition () $prob))
        (+ (pro-prob-wout-joint-of $pattern $partition $prob))))

;; 5. Joint-independent probability estimate (ji-prob-est & do-ji-prob)
(exec (surp s090 ji-prob-est)
    (, (pro-prob-wout-joint-of $pattern $partition $independent-prob)
       (eq-prob-of $pattern $partition $eq-prob))
    (O
        (pure
            (ji-prob-est-of $pattern $partition $prob)
            $prob
            (f64_to_string
                (product_f64
                    (f64_from_string $independent-prob)
                    (f64_from_string $eq-prob))))))

(exec (surp s100 do-ji-prob-start-empty)
    (, (do-ji-prob-request $pattern ()))
    (, (do-ji-prob-of $pattern () ())))

(exec (surp s100 do-ji-prob-start)
    (, (do-ji-prob-request $pattern $partitions)
       (DEF do-ji-prob-step $step-p $step-t))
    (O
        (+ (do-ji-prob-acc $pattern $partitions $partitions ()))
        (+ (exec (surp s101 do-ji-prob-step) $step-p $step-t))))

(DEF do-ji-prob-step
    (, (do-ji-prob-acc $pattern $partitions $remaining $prob-list)
       (DEF do-ji-prob-resolve $resolve-p $resolve-t))
    (O
        (pure
            (do-ji-prob-current $pattern $partitions $remaining $partition)
            $partition
            (car-atom (' $remaining)))
        (pure
            (do-ji-prob-rest $pattern $partitions $remaining $rest)
            $rest
            (cdr-atom (' $remaining)))
        (- (do-ji-prob-acc $pattern $partitions $remaining $prob-list))
        (+ (do-ji-prob-pending $pattern $partitions $remaining $prob-list))
        (+ (exec (surp s102 do-ji-prob-resolve) $resolve-p $resolve-t))))

(DEF do-ji-prob-resolve
    (, (do-ji-prob-pending $pattern $partitions $remaining $prob-list)
       (do-ji-prob-current $pattern $partitions $remaining $partition)
       (do-ji-prob-rest $pattern $partitions $remaining $rest)
       (ji-prob-est-of $pattern $partition $prob)
       (DEF do-ji-prob-step $step-p $step-t)
       (DEF do-ji-prob-final $final-p $final-t))
    (O
        (pure
            (do-ji-prob-acc $pattern $partitions $rest $new-prob-list)
            $new-prob-list
            (append (' ($prob-list ($prob)))))
        (- (do-ji-prob-pending $pattern $partitions $remaining $prob-list))
        (- (do-ji-prob-current $pattern $partitions $remaining $partition))
        (- (do-ji-prob-rest $pattern $partitions $remaining $rest))
        (+ (exec (surp s100 do-ji-prob-final) $final-p $final-t))
        (+ (exec (surp s101 do-ji-prob-step) $step-p $step-t))))

(DEF do-ji-prob-final
    (, (do-ji-prob-acc $pattern $partitions () $prob-list))
    (O
        (- (do-ji-prob-acc $pattern $partitions () $prob-list))
        (+ (do-ji-prob-of $pattern $partitions $prob-list))))

;; 6. Empirical probability (emp-prob-pbs)
(exec (surp s110 emp-prob-pbs-pattern-size)
    (, (isurp-pattern $pattern $support))
    (O
        (pure
            (emp-prob-pbs-pattern-size-of $pattern $size)
            $size
            (size-atom (' $pattern)))))

(exec (surp s111 emp-prob-pbs-universe)
    (, (INPUT DB-SIZE $db-size)
       (emp-prob-pbs-pattern-size-of $pattern $size))
    (O
        (pure
            (emp-prob-pbs-universe-count $pattern $universe-count)
            $universe-count
            (i64_to_string
                (pow_i64
                    (i64_from_string $db-size)
                    (i64_from_string $size))))))

(exec (surp s112 emp-prob-pbs-strength)
    (, (isurp-pattern $pattern $support)
       (emp-prob-pbs-universe-count $pattern $universe-count))
    (O
        (pure
            (emp-prob-pbs-of $pattern $prob)
            $prob
            (f64_to_string
                (div_f64
                    (f64_from_string $support)
                    (f64_from_string $universe-count))))))

;; 7. Interval, distance, and final ISurp value
(exec (surp s120 ji-interval)
    (, (do-ji-prob-of $pattern $partitions $prob-list))
    (O
        (pure
            (ji-prob-est-min-of $pattern $partitions $emin)
            $emin
            (min-atom (' $prob-list)))
        (pure
            (ji-prob-est-max-of $pattern $partitions $emax)
            $emax
            (max-atom (' $prob-list)))))

(exec (surp s121 ji-interval)
    (, (ji-prob-est-min-of $pattern $partitions $emin)
       (ji-prob-est-max-of $pattern $partitions $emax))
    (, (ji-prob-est-interval-of $pattern $partitions $emin $emax)))

(exec (surp s122 isurp-distance-request)
    (, (isurp-pattern $pattern $support)
       (ji-prob-partitions-of $pattern $partitions)
       (ji-prob-est-interval-of $pattern $partitions $emin $emax)
       (emp-prob-pbs-of $pattern $emp))
    (O
        (+ (isurp-new-interval-of $pattern $emin $emax))
        (pure
            (isurp-new-dst-of $pattern $direct-dst)
            $direct-dst
            (f64_to_string
                (max_f64
                    (sub_f64
                        (f64_from_string $emin)
                        (f64_from_string $emp))
                    (sub_f64
                        (f64_from_string $emp)
                        (f64_from_string $emax))
                    (f64_from_string 0.0))))))

(exec (surp s127 isurp-normalization-denom)
    (, (INPUT NORMALIZATION TRUE)
       (isurp-new-dst-of $pattern $dst)
       (emp-prob-pbs-of $pattern $emp)
       (isurp-new-interval-of $pattern $emin $emax))
    (O
        (pure
            (isurp-new-normalization-denom $pattern $dst $denom)
            $denom
            (max-atom (' ($emax $emp))))))

(exec (surp s128 isurp-normalization-candidate)
    (, (INPUT NORMALIZATION TRUE)
       (isurp-new-dst-of $pattern $dst)
       (isurp-new-normalization-denom $pattern $dst $denom))
    (O
        (pure
            (isurp-new-normalization-candidate $pattern $dst $candidate)
            $candidate
            (f64_to_string
                (div_f64
                    (f64_from_string $dst)
                    (f64_from_string $denom))))))

(exec (surp s129 isurp-normalized-final)
    (, (INPUT NORMALIZATION TRUE)
       (isurp-new-normalization-candidate $pattern $dst $candidate))
    (O
        (pure
            (isurp-of $pattern $value)
            $value
            (min-atom (' ($candidate 1.0))))))

(exec (surp s129 isurp-raw-final)
    (, (INPUT NORMALIZATION FALSE)
       (isurp-new-dst-of $pattern $dst))
    (O
        (pure
            (isurp-of $pattern $value)
            $value
            (min-atom (' ($dst 1.0))))))
