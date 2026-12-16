;; =============================================================================
;; src/surprisingness/isurp/independence-estimation.metta
;; =============================================================================
;; Purpose:
;;   1. Computes block probabilities pro-prob(B) = supp(B) / DB-SIZE^|B| and
;;      their partition product pro-prob-wout-joint(partition).
;;   2. Multiplies by eq-prob(partition) to obtain ji-prob-est(partition).
;;   3. Collects all partition estimates across do-ji-prob-request in order.
;;
;; Inputs:
;;   (INPUT DB-SIZE $db_size)
;;   (partition $pattern $partition)
;;   (block-support $pattern $partition $block $support)
;;   (eq-prob-of $pattern $partition $eq_prob)
;;   (do-ji-prob-request $pattern $partitions)
;;
;; Outputs:
;;   (pro-prob-wout-joint-of $pattern $partition $prob)
;;   (ji-prob-est-of $pattern $partition $prob)
;;   (do-ji-prob-of $pattern $partitions $prob_list)
;;
;; Priority Namespace: warmr_surp s080..s083, s090..s105
;; =============================================================================

(exec (warmr_surp s080 pro_block_universe)
  (, (INPUT DB-SIZE $db_size)
     (block-support $pattern $partition $block $support))
  (O (pure (pro-block-size $pattern $partition $block $sz) $sz (size-atom (' $block)))
     (pure (pro-block-universe-count $pattern $partition $block $uc) $uc
       (i64_to_string
         (pow_i64
           (i64_from_string $db_size)
           (i64_from_string (size-atom (' $block))))))))

(exec (warmr_surp s081 pro_block_prob)
  (, (block-support $pattern $partition $block $support)
     (pro-block-universe-count $pattern $partition $block $uc))
  (O (pure (pro-block-prob $pattern $partition $block $prob) $prob
       (f64_to_string
         (div_f64
           (f64_from_string $support)
           (f64_from_string $uc))))))

(exec (warmr_surp s082 pro_partition_start)
  (, (partition $pattern $partition)
     (DEF pro_partition_done_fn $dp $dt)
     (DEF pro_partition_next_fn $np $nt))
  (O (+ (pro-partition-acc $pattern $partition $partition 1.0))
     (+ (exec (warmr_surp s083 pro_partition_done) $dp $dt))
     (+ (exec (warmr_surp s084 pro_partition_next) $np $nt))))

(DEF pro_partition_done_fn
  (, (pro-partition-acc $pattern $partition () $acc))
  (O (- (pro-partition-acc $pattern $partition () $acc))
     (+ (pro-prob-wout-joint-of $pattern $partition $acc))))

(DEF pro_partition_next_fn
  (, (pro-partition-acc $pattern $partition $rem $acc)
     (DEF pro_partition_resolve_fn $res_p $res_t))
  (O (pure (pro-partition-cur $pattern $partition $rem $blk) $blk (car-atom (' $rem)))
     (pure (pro-partition-rest $pattern $partition $rem $rest) $rest (cdr-atom (' $rem)))
     (- (pro-partition-acc $pattern $partition $rem $acc))
     (+ (pro-partition-pend $pattern $partition $rem $acc))
     (+ (exec (warmr_surp s085 pro_partition_resolve) $res_p $res_t))))

(DEF pro_partition_resolve_fn
  (, (pro-partition-pend $pattern $partition $rem $acc)
     (pro-partition-cur $pattern $partition $rem $blk)
     (pro-partition-rest $pattern $partition $rem $rest)
     (pro-block-prob $pattern $partition $blk $bp)
     (DEF pro_partition_done_fn $dp $dt)
     (DEF pro_partition_next_fn $np $nt))
  (O (pure (pro-partition-acc $pattern $partition $rest $new_acc) $new_acc
       (f64_to_string
         (product_f64
           (f64_from_string $acc)
           (f64_from_string $bp))))
     (- (pro-partition-pend $pattern $partition $rem $acc))
     (- (pro-partition-cur $pattern $partition $rem $blk))
     (- (pro-partition-rest $pattern $partition $rem $rest))
     (+ (exec (warmr_surp s083 pro_partition_done) $dp $dt))
     (+ (exec (warmr_surp s084 pro_partition_next) $np $nt))))

;; Joint-independence estimate per partition
(exec (warmr_surp s090 ji_prob_est)
  (, (pro-prob-wout-joint-of $pattern $partition $ind_prob)
     (eq-prob-of $pattern $partition $eq_prob))
  (O (pure (ji-prob-est-of $pattern $partition $prob) $prob
       (f64_to_string
         (product_f64
           (f64_from_string $ind_prob)
           (f64_from_string $eq_prob))))))

;; Collect partition estimates across all partitions of pattern
(exec (warmr_surp s100 do_ji_prob_start_empty)
  (, (do-ji-prob-request $pattern ()))
  (O (+ (do-ji-prob-of $pattern () ()))))

(exec (warmr_surp s100 do_ji_prob_start)
  (, (do-ji-prob-request $pattern $partitions)
     (DEF do_ji_prob_done_fn $dp $dt)
     (DEF do_ji_prob_step_fn $sp $st))
  (O (+ (do-ji-prob-acc $pattern $partitions $partitions ()))
     (+ (exec (warmr_surp s101 do_ji_prob_done) $dp $dt))
     (+ (exec (warmr_surp s102 do_ji_prob_step) $sp $st))))

(DEF do_ji_prob_done_fn
  (, (do-ji-prob-acc $pattern $partitions () $prob_list))
  (O (- (do-ji-prob-acc $pattern $partitions () $prob_list))
     (+ (do-ji-prob-of $pattern $partitions $prob_list))))

(DEF do_ji_prob_step_fn
  (, (do-ji-prob-acc $pattern $partitions $rem $prob_list)
     (DEF do_ji_prob_resolve_fn $rp $rt))
  (O (pure (do-ji-prob-cur $pattern $partitions $rem $part) $part (car-atom (' $rem)))
     (pure (do-ji-prob-rest $pattern $partitions $rem $rest) $rest (cdr-atom (' $rem)))
     (- (do-ji-prob-acc $pattern $partitions $rem $prob_list))
     (+ (do-ji-prob-pend $pattern $partitions $rem $prob_list))
     (+ (exec (warmr_surp s103 do_ji_prob_resolve) $rp $rt))))

(DEF do_ji_prob_resolve_fn
  (, (do-ji-prob-pend $pattern $partitions $rem $prob_list)
     (do-ji-prob-cur $pattern $partitions $rem $part)
     (do-ji-prob-rest $pattern $partitions $rem $rest)
     (ji-prob-est-of $pattern $part $prob)
     (DEF do_ji_prob_done_fn $dp $dt)
     (DEF do_ji_prob_step_fn $sp $st))
  (O (pure (do-ji-prob-acc $pattern $partitions $rest $new_list) $new_list
       (append (' ($prob_list ($prob)))))
     (- (do-ji-prob-pend $pattern $partitions $rem $prob_list))
     (- (do-ji-prob-cur $pattern $partitions $rem $part))
     (- (do-ji-prob-rest $pattern $partitions $rem $rest))
     (+ (exec (warmr_surp s101 do_ji_prob_done) $dp $dt))
     (+ (exec (warmr_surp s102 do_ji_prob_step) $sp $st))))
