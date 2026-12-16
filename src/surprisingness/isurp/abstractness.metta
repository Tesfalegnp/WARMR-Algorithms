;; =============================================================================
;; src/surprisingness/isurp/abstractness.metta
;; =============================================================================
;; Purpose:
;;   Syntactic abstractness ranking for partition blocks relative to each
;;   joint variable, reproducing Pattern-miner-mm2's tie-breaking hierarchy:
;;     1. open-clause count containing $var and at least one other variable (1e15)
;;     2. smaller block size priority (5e12 - size * 1e12)
;;     3. larger empirical support
;;
;; Input:
;;   (abstractness-sort-request $pattern $partition $var)
;;
;; Outputs:
;;   (most-abstract-block $pattern $partition $var $block)
;;   (most-abstract-block-support $pattern $partition $var $block $support)
;;
;; Priority Namespace: warmr_surp s060..s078
;; =============================================================================

(exec (warmr_surp s060 abstract_copy_block)
  (, (abstractness-sort-request $pattern $partition $var)
     (block $pattern $partition $block))
  (O (+ (abstract-copy-block $pattern $partition $block $block))))

(exec (warmr_surp s060 abstract_block_size)
  (, (abstractness-sort-request $pattern $partition $var)
     (block $pattern $partition $block))
  (O (pure (abstract-block-size $pattern $partition $block $size) $size
       (size-atom (' $block)))))

(exec (warmr_surp s061 abstract_size_priority)
  (, (abstract-block-size $pattern $partition $block $size))
  (O (pure (abstract-size-priority $pattern $partition $block $priority) $priority
       (i64_to_string
         (sub_i64
           (i64_from_string 5000000000000)
           (product_i64
             (i64_from_string $size)
             (i64_from_string 1000000000000)))))))

(exec (warmr_surp s060 abstract_block_iterator)
  (, (abstract-copy-block $pattern $partition $block $copy)
     (exec (warmr_surp s060 abstract_block_iterator) $src $sink))
  (O (pure (abstract-block-clause $pattern $partition $block $clause) $clause
       (car-atom (' $copy)))
     (pure (abstract-copy-block $pattern $partition $block $tail) $tail
       (cdr-atom (' $copy)))
     (- (abstract-copy-block $pattern $partition $block $copy))
     (+ (exec (warmr_surp s060 abstract_block_iterator) $src $sink))))

(exec (warmr_surp s062 abstract_clause_args_start)
  (, (abstractness-sort-request $pattern $partition $var)
     (abstract-block-clause $pattern $partition $block $clause))
  (O (pure (abstract-clause-args $pattern $partition $var $block $clause $args) $args
       (cdr-atom (' $clause)))))

(exec (warmr_surp s063 abstract_clause_args_walk)
  (, (abstract-clause-args $pattern $partition $var $block $clause $remaining)
     (exec (warmr_surp s063 abstract_clause_args_walk) $src $sink))
  (O (pure (abstract-clause-arg $pattern $partition $var $block $clause $arg) $arg
       (car-atom (' $remaining)))
     (pure (abstract-clause-args $pattern $partition $var $block $clause $rest) $rest
       (cdr-atom (' $remaining)))
     (- (abstract-clause-args $pattern $partition $var $block $clause $remaining))
     (+ (exec (warmr_surp s063 abstract_clause_args_walk) $src $sink))))

(exec (warmr_surp s064 abstract_clause_arg_scan)
  (, (abstract-clause-arg $pattern $partition $var $block $clause $arg))
  (O (+ (abstract-term-scan $pattern $partition $var $arg))))

(exec (warmr_surp s064 abstract_term_has_var_direct)
  (, (abstract-term-scan $pattern $partition (var $n) (var $n)))
  (O (+ (abstract-term-has-var $pattern $partition (var $n) (var $n)))))

(exec (warmr_surp s064 abstract_term_has_other_var_direct)
  (, (abstract-term-scan $pattern $partition (var $n) (var $m)))
  (O (pure (abstract-term-other-var? $pattern $partition (var $n) (var $m) $diff) $diff
       (ne_i32 (i32_from_string $n) (i32_from_string $m)))))

(exec (warmr_surp s065 abstract_term_has_other_var_emit)
  (, (abstract-term-other-var? $pattern $partition $var $term true))
  (O (+ (abstract-term-has-other-var $pattern $partition $var $term))))

(exec (warmr_surp s064 abstract_term_compound_check)
  (, (abstract-term-scan $pattern $partition $var $term))
  (O (pure (abstract-term-is-compound $pattern $partition $var $term $is_cmp) $is_cmp
       (i8_to_string (is_exp (' $term))))))

(exec (warmr_surp s065 abstract_term_children_start)
  (, (abstract-term-is-compound $pattern $partition $var $term 1))
  (O (pure (abstract-term-children $pattern $partition $var $term $children) $children
       (cdr-atom (' $term)))))

(exec (warmr_surp s066 abstract_term_children_walk)
  (, (abstract-term-children $pattern $partition $var $term $remaining)
     (exec (warmr_surp s066 abstract_term_children_walk) $src $sink))
  (O (pure (abstract-term-child $pattern $partition $var $term $remaining $child) $child
       (car-atom (' $remaining)))
     (pure (abstract-term-children $pattern $partition $var $term $rest) $rest
       (cdr-atom (' $remaining)))
     (- (abstract-term-children $pattern $partition $var $term $remaining))
     (+ (exec (warmr_surp s066 abstract_term_children_walk) $src $sink))))

(exec (warmr_surp s067 abstract_term_child_scan)
  (, (abstract-term-child $pattern $partition $var $term $remaining $child))
  (O (+ (abstract-term-scan $pattern $partition $var $child))))

(exec (warmr_surp s068 abstract_term_has_var_from_child)
  (, (abstract-term-child $pattern $partition $var $term $remaining $child)
     (abstract-term-has-var $pattern $partition $var $child))
  (O (+ (abstract-term-has-var $pattern $partition $var $term))))

(exec (warmr_surp s068 abstract_term_has_other_var_from_child)
  (, (abstract-term-child $pattern $partition $var $term $remaining $child)
     (abstract-term-has-other-var $pattern $partition $var $child))
  (O (+ (abstract-term-has-other-var $pattern $partition $var $term))))

(exec (warmr_surp s069 abstract_clause_has_var)
  (, (abstract-clause-arg $pattern $partition $var $block $clause $arg)
     (abstract-term-has-var $pattern $partition $var $arg))
  (O (+ (abstract-clause-has-var $pattern $partition $var $block $clause))))

(exec (warmr_surp s069 abstract_clause_has_other_var)
  (, (abstract-clause-arg $pattern $partition $var $block $clause $arg)
     (abstract-term-has-other-var $pattern $partition $var $arg))
  (O (+ (abstract-clause-has-other-var $pattern $partition $var $block $clause))))

(exec (warmr_surp s070 abstract_open_mark)
  (, (abstract-clause-has-var $pattern $partition $var $block $clause)
     (abstract-clause-has-other-var $pattern $partition $var $block $clause))
  (O (+ (abstract-open-clause $pattern $partition $var $block $clause))))

(exec (warmr_surp s070 abstract_open_pending_init)
  (, (abstractness-sort-request $pattern $partition $var)
     (block $pattern $partition $block))
  (O (+ (abstract-open-pending $pattern $partition $var $block))))

;; Count open clauses cleanly (0 fallback runs after count!)
(exec (warmr_surp s071 abstract_open_total_count)
  (, (abstract-open-pending $pattern $partition $var $block)
     (abstract-open-clause $pattern $partition $var $block $clause))
  (O (count (abstract-open-total $pattern $partition $var $block $score) $score $clause)
     (- (abstract-open-pending $pattern $partition $var $block))))

(exec (warmr_surp s072 abstract_open_total_zero)
  (, (abstract-open-pending $pattern $partition $var $block))
  (O (+ (abstract-open-total $pattern $partition $var $block 0))
     (- (abstract-open-pending $pattern $partition $var $block))))

;; Weighted block score
(exec (warmr_surp s073 abstract_block_score)
  (, (abstract-open-total $pattern $partition $var $block $open_total)
     (abstract-size-priority $pattern $partition $block $size_prio)
     (block-support $pattern $partition $block $support))
  (O (pure (abstract-block-score $pattern $partition $var $block $score) $score
       (i64_to_string
         (sum_i64
           (product_i64
             (i64_from_string $open_total)
             (i64_from_string 1000000000000000))
           (i64_from_string $size_prio)
           (i64_from_string $support))))))

;; Best-block fold over partition blocks
(exec (warmr_surp s074 abstract_best_start)
  (, (abstractness-sort-request $pattern $partition $var)
     (DEF abstract_best_step_fn $step_p $step_t))
  (O (pure (abstract-best-first $pattern $partition $var $first) $first
       (car-atom (' $partition)))
     (pure (abstract-best-rest $pattern $partition $var $rest) $rest
       (cdr-atom (' $partition)))
     (+ (exec (warmr_surp s075 abstract_best_step) $step_p $step_t))))

(exec (warmr_surp s074 abstract_best_acc_start)
  (, (abstract-best-first $pattern $partition $var $first)
     (abstract-best-rest $pattern $partition $var $rest)
     (abstract-block-score $pattern $partition $var $first $score))
  (O (+ (abstract-best-acc $pattern $partition $var $rest $first $score))))

(DEF abstract_best_step_fn
  (, (abstract-best-acc $pattern $partition $var $remaining $best_block $best_score)
     (DEF abstract_best_resolve_fn $res_p $res_t))
  (O (pure (abstract-best-current $pattern $partition $var $remaining $current) $current
       (car-atom (' $remaining)))
     (pure (abstract-best-tail $pattern $partition $var $remaining $tail) $tail
       (cdr-atom (' $remaining)))
     (- (abstract-best-acc $pattern $partition $var $remaining $best_block $best_score))
     (+ (abstract-best-pending $pattern $partition $var $remaining $best_block $best_score))
     (+ (exec (warmr_surp s076 abstract_best_resolve) $res_p $res_t))))

(DEF abstract_best_resolve_fn
  (, (abstract-best-pending $pattern $partition $var $remaining $best_block $best_score)
     (abstract-best-current $pattern $partition $var $remaining $current)
     (abstract-best-tail $pattern $partition $var $remaining $tail)
     (abstract-block-score $pattern $partition $var $current $curr_score)
     (DEF abstract_best_step_fn $step_p $step_t)
     (DEF abstract_best_final_fn $fin_p $fin_t))
  (O (pure (abstract-current-better? $pattern $partition $var $remaining $better) $better
       (gt_i64 (i64_from_string $curr_score) (i64_from_string $best_score)))
     (+ (exec (warmr_surp s077 abstract_best_keep)
          (, (abstract-best-pending $p $pt $v $rem $bb $bs)
             (abstract-best-current $p $pt $v $rem $cur)
             (abstract-best-tail $p $pt $v $rem $tl)
             (abstract-current-better? $p $pt $v $rem false))
          (O (- (abstract-best-pending $p $pt $v $rem $bb $bs))
             (- (abstract-best-current $p $pt $v $rem $cur))
             (- (abstract-best-tail $p $pt $v $rem $tl))
             (- (abstract-current-better? $p $pt $v $rem false))
             (+ (abstract-best-acc $p $pt $v $tl $bb $bs)))))
     (+ (exec (warmr_surp s077 abstract_best_replace)
          (, (abstract-best-pending $p $pt $v $rem $bb $bs)
             (abstract-best-current $p $pt $v $rem $cur)
             (abstract-best-tail $p $pt $v $rem $tl)
             (abstract-block-score $p $pt $v $cur $cs)
             (abstract-current-better? $p $pt $v $rem true))
          (O (- (abstract-best-pending $p $pt $v $rem $bb $bs))
             (- (abstract-best-current $p $pt $v $rem $cur))
             (- (abstract-best-tail $p $pt $v $rem $tl))
             (- (abstract-current-better? $p $pt $v $rem true))
             (+ (abstract-best-acc $p $pt $v $tl $cur $cs)))))
     (+ (exec (warmr_surp s078 abstract_best_final) $fin_p $fin_t))
     (+ (exec (warmr_surp s075 abstract_best_step) $step_p $step_t))))

(DEF abstract_best_final_fn
  (, (abstract-best-acc $pattern $partition $var () $best_block $best_score))
  (O (- (abstract-best-acc $pattern $partition $var () $best_block $best_score))
     (+ (most-abstract-block $pattern $partition $var $best_block))))

(exec (warmr_surp s079 most_abstract_support)
  (, (most-abstract-block $pattern $partition $var $block)
     (block-support $pattern $partition $block $support))
  (O (+ (most-abstract-block-support $pattern $partition $var $block $support))))

