;; =============================================================================
;; src/compatibility/mm2-utils.metta
;; =============================================================================
;; Purpose:
;;   Shared utilities for WARMR's Pattern Miner MM2 compatibility mode:
;;   - Complete-match (homomorphic valuation) support counting via MORK `count`
;;   - Mode-selectable support gate (`cached` and `uncached`)
;;   - Canonicalization of indexed conjunctions (sort + unique + alpha-normalize)
;;   - Threshold comparison (`support-at-least`), combinatorics (`total-counts`),
;;     and interval distance (`dst-from-interval`)
;; =============================================================================

;; Compare support >= threshold using 64-bit integer comparison.
((support-at-least $context $support $threshold -> $out)
    (, (support-at-least-request $context $support $threshold $out))
    (O
        (pure
            ($out $context $support $passes)
            $passes
            (ge_i64
                (i64_from_string $support)
                (i64_from_string $threshold)))
        (- (support-at-least-request
            $context $support $threshold $out))))

;; Support cache helpers: drop hit, count miss, deliver cached/counted result.
((support-cache-drop-hit -> removed)
    (, (support-cache-work $candidate)
       (support-cache $candidate $support))
    (O (- (support-cache-work $candidate))))

((support-cache-count-miss $priority -> counted)
    (, (support-cache-work $candidate))
    (O
        (+ (support-cache $candidate 0))
        (pure
            (exec $priority
                $query
                (O
                    (count
                        (support-cache $candidate $support)
                        $support
                        $query)
                    (- (support-cache $candidate 0))))
            $query
            (indices_to_vars
                (cons , (' $candidate))))
        (- (support-cache-work $candidate))))

((support-cache-deliver -> delivered)
    (, (support-cache-wait $out $context $candidate)
       (support-cache $candidate $support))
    (O
        (+ ($out $context $candidate $support))
        (- (support-cache-wait $out $context $candidate))))

;; Mode-selectable complete-match support gate (`cached` or `uncached`).
((support-gate
    cached
    $fact
    $context
    $candidate
    $hit-priority
    $count-priority
    $deliver-priority
    -> $out)
    (, $fact
       ((support-cache-drop-hit -> removed) $hit-p $hit-t)
       ((support-cache-count-miss $count-priority -> counted)
        $count-p $count-t)
       ((support-cache-deliver -> delivered) $deliver-p $deliver-t))
    (O
        (+ (support-cache-wait $out $context $candidate))
        (+ (support-cache-work $candidate))
        (+ (exec $hit-priority $hit-p $hit-t))
        (+ (exec $count-priority $count-p $count-t))
        (+ (exec $deliver-priority $deliver-p $deliver-t))
        (- $fact)))

((support-gate
    uncached
    $fact
    $context
    $candidate
    $hit-priority
    $count-priority
    $deliver-priority
    -> $out)
    (, $fact)
    (O
        (+ ($out $context $candidate 0))
        (pure
            (exec $count-priority
                $query
                (O
                    (count
                        ($out $context $candidate $support)
                        $support
                        $query)
                    (- ($out $context $candidate 0))))
            $query
            (indices_to_vars
                (cons , (' $candidate))))
        (- $fact)))

;; Drop / replace / emit helpers.
((drop-matched $fact -> removed)
    (, $fact)
    (O (- $fact)))

((replace-matched $fact $replacement -> replaced)
    (, $fact)
    (O
        (+ $replacement)
        (- $fact)))

((emit-from-matches-2 $first $second $result -> emitted)
    (, $first $second)
    (O (+ $result)))

((emit-from-matches-3 $first $second $third $result -> emitted)
    (, $first $second $third)
    (O (+ $result)))

((emit-from-matches-4 $first $second $third $fourth $result -> emitted)
    (, $first $second $third $fourth)
    (O (+ $result)))

;; Canonicalize indexed conjunction: sort-atom -> unique-atom -> indices_to_vars -> vars_to_indices.
(DEF canonicalize-indexed-dedup-fn
    (, (canonicalize-indexed-sorted $context $out $sorted $vars-priority)
       (DEF canonicalize-indexed-to-vars-fn $vars-p $vars-t))
    (O
        (pure
            (canonicalize-indexed-deduped $context $out $deduped)
            $deduped
            (unique-atom (' $sorted)))
        (- (canonicalize-indexed-sorted $context $out $sorted $vars-priority))
        (+ (exec $vars-priority $vars-p $vars-t))))

(DEF canonicalize-indexed-to-vars-fn
    (, (canonicalize-indexed-deduped $context $out $deduped))
    (O
        (pure
            (canonicalize-indexed-vars $context $out $as-vars)
            $as-vars
            (indices_to_vars (' $deduped)))
        (- (canonicalize-indexed-deduped $context $out $deduped))))

(DEF canonicalize-indexed-to-indices-fn
    (, (canonicalize-indexed-vars $context $out $as-vars))
    (O
        (pure
            ($out $context $candidate)
            $candidate
            (vars_to_indices (' $as-vars)))
        (- (canonicalize-indexed-vars $context $out $as-vars))))

((canonicalize-indexed-conjunction
    $fact $context $candidate $vars-priority $indices-priority -> $out)
    (, $fact
       (DEF canonicalize-indexed-dedup-fn $dedup-p $dedup-t)
       (DEF canonicalize-indexed-to-indices-fn $indices-p $indices-t))
    (O
        (pure
            (canonicalize-indexed-sorted $context $out $sorted $vars-priority)
            $sorted
            (sort-atom (' $candidate)))
        (+ (exec $vars-priority $dedup-p $dedup-t))
        (+ (exec $indices-priority $indices-p $indices-t))
        (- $fact)))

;; Measure conjunction length.
((conjunction-size $fact $context $conjunction -> $out)
    (, $fact)
    (O
        (pure
            ($out $context $conjunction $size)
            $size
            (size-atom (' $conjunction)))
        (- $fact)))

;; Distance from an empirical value to an interval [emin, emax].
((dst-from-interval $pattern $emin $emax $emp -> $out)
    (, (dst-request $pattern $emin $emax $emp $out))
    (O
        (pure
            (dst-above? $pattern $emin $emax $emp $out $above)
            $above
            (gt_f64
                (f64_from_string $emp)
                (f64_from_string $emax)))
        (pure
            (dst-below? $pattern $emin $emax $emp $out $below)
            $below
            (lt_f64
                (f64_from_string $emp)
                (f64_from_string $emin)))
        (pure
            (dst-inside? $pattern $emin $emax $emp $out $inside)
            $inside
            (and_bool
                (le_f64
                    (f64_from_string $emin)
                    (f64_from_string $emp))
                (le_f64
                    (f64_from_string $emp)
                    (f64_from_string $emax))))))
