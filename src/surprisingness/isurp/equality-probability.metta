;; =============================================================================
;; src/surprisingness/isurp/equality-probability.metta
;; =============================================================================
;; Purpose:
;;   Identifies joint variables across partition blocks and computes the
;;   equality-constraint probability factor eq-prob(partition) =
;;     1.0                                      if no joint vars
;;     1 / DB-SIZE ^ sum_{v in Joint} (b(v)-1)  otherwise
;;
;; Inputs:
;;   (partition $pattern $partition)
;;   (block $pattern $partition $block)
;;   (INPUT DB-SIZE $db-size)
;;
;; Outputs:
;;   (eq-joint-var $pattern $partition $var)
;;   (abstractness-sort-request $pattern $partition $var)
;;   (eq-var-factor $pattern $partition $var $factor)
;;   (eq-prob-of $pattern $partition $prob)
;;
;; Priority Namespace: warmr_surp s050..s059, s084..s089
;; =============================================================================

(exec (warmr_surp s050 eq_copy_block)
  (, (block $pattern $partition $block))
  (O (+ (eq-copy-block $pattern $partition $block $block))))

(exec (warmr_surp s051 eq_block_iterator)
  (, (eq-copy-block $pattern $partition $block $copy)
     (exec (warmr_surp s051 eq_block_iterator) $src $sink))
  (O (pure (eq-block-clause $pattern $partition $block $clause) $clause
       (car-atom (' $copy)))
     (pure (eq-copy-block $pattern $partition $block $tail) $tail
       (cdr-atom (' $copy)))
     (- (eq-copy-block $pattern $partition $block $copy))
     (+ (exec (warmr_surp s051 eq_block_iterator) $src $sink))))

(exec (warmr_surp s052 eq_clause_args_start)
  (, (eq-block-clause $pattern $partition $block $clause))
  (O (pure (eq-clause-args $pattern $partition $block $clause $args) $args
       (cdr-atom (' $clause)))))

(exec (warmr_surp s053 eq_clause_args_walk)
  (, (eq-clause-args $pattern $partition $block $clause $rem)
     (exec (warmr_surp s053 eq_clause_args_walk) $src $sink))
  (O (pure (eq-clause-arg $pattern $partition $block $clause $arg) $arg
       (car-atom (' $rem)))
     (pure (eq-clause-args $pattern $partition $block $clause $rest) $rest
       (cdr-atom (' $rem)))
     (- (eq-clause-args $pattern $partition $block $clause $rem))
     (+ (exec (warmr_surp s053 eq_clause_args_walk) $src $sink))))

(exec (warmr_surp s054 eq_clause_arg_scan)
  (, (eq-clause-arg $pattern $partition $block $clause $arg)
     (DEF eq_term_scan_step_fn $sp $st))
  (O (+ (eq-term-todo $pattern $partition $block $arg))
     (+ (eq-term-scan $pattern $partition $block $arg))
     (+ (exec (warmr_surp s055 eq_term_scan_step) $sp $st))))

(DEF eq_term_scan_step_fn
  (, (eq-term-todo $pattern $partition $block (var $n)))
  (O (- (eq-term-todo $pattern $partition $block (var $n)))
     (+ (eq-block-has-var $pattern $partition $block (var $n)))
     (+ (eq-any-var $pattern $partition (var $n)))))

(exec (warmr_surp s054 eq_term_compound_sched)
  (, (eq-clause-arg $pattern $partition $block $clause $arg)
     (DEF eq_term_compound_fn $cp $ct))
  (O (+ (exec (warmr_surp s055 eq_term_compound_check) $cp $ct))))

(DEF eq_term_compound_fn
  (, (eq-term-todo $pattern $partition $block $term)
     (DEF eq_term_children_start_fn $csp $cst))
  (O (- (eq-term-todo $pattern $partition $block $term))
     (pure (eq-term-is-compound $pattern $partition $block $term $is_cmp) $is_cmp
       (i8_to_string (is_exp (' $term))))
     (+ (exec (warmr_surp s056 eq_term_children_start) $csp $cst))))

(DEF eq_term_children_start_fn
  (, (eq-term-is-compound $pattern $partition $block $term 1)
     (DEF eq_term_children_walk_fn $wp $wt))
  (O (- (eq-term-is-compound $pattern $partition $block $term 1))
     (pure (eq-term-children $pattern $partition $block $term $children) $children
       (cdr-atom (' $term)))
     (+ (exec (warmr_surp s057 eq_term_children_walk) $wp $wt))))

(DEF eq_term_children_walk_fn
  (, (eq-term-children $pattern $partition $block $term $rem)
     (DEF eq_term_scan_step_fn $sp $st)
     (DEF eq_term_compound_fn $cp $ct)
     (DEF eq_term_children_walk_fn $wp $wt))
  (O (pure (eq-term-child-tmp $pattern $partition $block $term $rem $child) $child
       (car-atom (' $rem)))
     (pure (eq-term-children $pattern $partition $block $term $rest) $rest
       (cdr-atom (' $rem)))
     (- (eq-term-children $pattern $partition $block $term $rem))
     (+ (exec (warmr_surp s055 eq_term_push_child)
          (, (eq-term-child-tmp $p $pt $b $t $r $ch))
          (O (- (eq-term-child-tmp $p $pt $b $t $r $ch))
             (+ (eq-term-scan $p $pt $b $ch))
             (+ (eq-term-todo $p $pt $b $ch))
             (+ (exec (warmr_surp s055 eq_term_scan_step) $sp $st))
             (+ (exec (warmr_surp s055 eq_term_compound_check) $cp $ct)))))
     (+ (exec (warmr_surp s057 eq_term_children_walk) $wp $wt))))

;; Joint variable detection: count distinct blocks per variable; joint iff > 1
(exec (warmr_surp s058 eq_var_block_cnt_start)
  (, (eq-any-var $pattern $partition $var)
     (exec (warmr_surp s058 eq_var_block_cnt_start) $src $sink))
  (O (+ (exec (warmr_surp s058 eq_var_block_cnt_run)
          (, (eq-any-var $p $pt $v)
             (eq-block-has-var $p $pt $blk $v))
          (O (count (eq-var-block-cnt $p $pt $v $cnt) $cnt $blk))))))

(exec (warmr_surp s059 eq_classify_var_jointness)
  (, (eq-var-block-cnt $pattern $partition $var $cnt)
     (DEF eq_classify_branch_fn $bp $bt))
  (O (pure (eq-var-is-joint? $pattern $partition $var $is_j) $is_j
       (gt_i64 (i64_from_string $cnt) (i64_from_string 1)))
     (+ (exec (warmr_surp s059 eq_classify_branch) $bp $bt))))

(DEF eq_classify_branch_fn
  (, (eq-var-is-joint? $pattern $partition $var $is_j))
  (O (+ (exec (warmr_surp s059 eq_emit_joint)
          (, (eq-var-is-joint? $p $pt $v true))
          (O (+ (eq-joint-var $p $pt $v))
             (+ (abstractness-sort-request $p $pt $v)))))
     (+ (exec (warmr_surp s059 eq_emit_non_joint)
          (, (eq-var-is-joint? $p $pt $v false))
          (O (+ (eq-non-joint-var $p $pt $v)))))))

;; Connected block count, per-variable factor, and partition eq-prob (s086..s089)
(exec (warmr_surp s086 eq_init_partition_counts)
  (, (partition $pattern $partition))
  (O (+ (eq-pair-cnt-pend $pattern $partition))
     (+ (eq-jvar-cnt-pend $pattern $partition))))

(exec (warmr_surp s086 eq_connected_block_count)
  (, (eq-joint-var $pattern $partition $var)
     (exec (warmr_surp s086 eq_connected_block_count) $src $sink))
  (O (+ (exec (warmr_surp s086 eq_connected_block_count)
          (, (eq-block-has-var $p $pt $block $v))
          (O (count (eq-connected-block-count $p $pt $v $cnt) $cnt $block))))))

(exec (warmr_surp s086 eq_joint_block_pair)
  (, (eq-joint-var $pattern $partition $var)
     (eq-block-has-var $pattern $partition $block $var))
  (O (+ (eq-joint-block-pair $pattern $partition $var $block))))

(exec (warmr_surp s087 eq_var_factor)
  (, (eq-connected-block-count $pattern $partition $var $count)
     (INPUT DB-SIZE $db_size))
  (O (pure (eq-var-factor $pattern $partition $var $factor) $factor
       (f64_to_string
         (div_f64
           (f64_from_string 1.0)
           (f64_from_string
             (i64_to_string
               (pow_i64
                 (i64_from_string $db_size)
                 (sub_i64
                   (i64_from_string $count)
                   (i64_from_string 1))))))))))

(exec (warmr_surp s087 eq_joint_block_pair_count)
  (, (eq-pair-cnt-pend $pattern $partition)
     (eq-joint-block-pair $pattern $partition $var $block))
  (O (count (eq-joint-block-pair-count $pattern $partition $cnt) $cnt ($var $block))
     (- (eq-pair-cnt-pend $pattern $partition))))

(exec (warmr_surp s087 eq_joint_var_count)
  (, (eq-jvar-cnt-pend $pattern $partition)
     (eq-joint-var $pattern $partition $var))
  (O (count (eq-joint-var-count $pattern $partition $cnt) $cnt $var)
     (- (eq-jvar-cnt-pend $pattern $partition))))

(exec (warmr_surp s088 eq_joint_block_pair_zero)
  (, (eq-pair-cnt-pend $pattern $partition))
  (O (+ (eq-joint-block-pair-count $pattern $partition 0))
     (- (eq-pair-cnt-pend $pattern $partition))))

(exec (warmr_surp s088 eq_joint_var_zero)
  (, (eq-jvar-cnt-pend $pattern $partition))
  (O (+ (eq-joint-var-count $pattern $partition 0))
     (- (eq-jvar-cnt-pend $pattern $partition))))

;; Exponent = pair_count - var_count (0 when no joint vars -> DB-SIZE^0 = 1 -> prob = 1.0)
(exec (warmr_surp s089 eq_prob_from_counts)
  (, (eq-joint-block-pair-count $pattern $partition $pair_cnt)
     (eq-joint-var-count $pattern $partition $var_cnt)
     (INPUT DB-SIZE $db_size))
  (O (pure (eq-prob-of $pattern $partition $prob) $prob
       (f64_to_string
         (div_f64
           (f64_from_string 1.0)
           (f64_from_string
             (i64_to_string
               (pow_i64
                 (i64_from_string $db_size)
                 (sub_i64
                   (i64_from_string $pair_cnt)
                   (i64_from_string $var_cnt))))))))))
