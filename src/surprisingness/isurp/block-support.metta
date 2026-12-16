;; =============================================================================
;; src/surprisingness/isurp/block-support.metta
;; =============================================================================
;; Purpose:
;;   Evaluates complete-match support for each unique partition block using
;;   standard MORK `count` (compatible with both bundled bin/mork and dec4),
;;   and integrates with WARMR's run-scoped support cache when (SUPPORT_CACHE TRUE).
;;
;; Inputs:
;;   (block $pattern $partition $block)
;;   (optional) (SUPPORT_CACHE TRUE | FALSE)
;;   (optional) (CACHE_RUN_ID <id>)
;;   (optional) (empirical-support $pattern AUTO)
;;
;; Outputs:
;;   (block-support $pattern $partition $block $support)
;;   (empirical-support $pattern $support)   [if AUTO requested]
;;
;; Priority Namespace: warmr_surp s040..s049
;; =============================================================================

(exec (warmr_surp s040 surp_cache_init_scope)
  (, (SUPPORT_CACHE $flag))
  (O (+ (surp_active_cache_scope default))))

(exec (warmr_surp s041 surp_cache_override_scope)
  (, (CACHE_RUN_ID $id)
     (surp_active_cache_scope default))
  (O (- (surp_active_cache_scope default))
     (+ (surp_active_cache_scope $id))))

;; Deduplicate distinct block requests and auto-support requests
(exec (warmr_surp s042 collect_block_support_req)
  (, (block $pattern $partition $block))
  (O (+ (surp_block_req $block))))

(exec (warmr_surp s042 collect_auto_emp_req)
  (, (empirical-support $pattern AUTO))
  (O (+ (surp_block_req $pattern))))

;; Cache HIT path when SUPPORT_CACHE TRUE
(exec (warmr_surp s043 surp_block_cache_hit)
  (, (SUPPORT_CACHE TRUE)
     (surp_active_cache_scope $scope)
     (surp_block_req $block)
     (support_cache $scope complete_match (var 0) $block $cnt))
  (O (- (surp_block_req $block))
     (+ (surp_block_raw_sup $block $cnt))))

;; Cache MISS recording when SUPPORT_CACHE TRUE
(exec (warmr_surp s044 surp_block_cache_miss_mark)
  (, (SUPPORT_CACHE TRUE)
     (surp_active_cache_scope $scope)
     (surp_block_req $block))
  (O (+ (surp_block_store_pend $scope $block))))

;; Evaluate remaining uncached block requests via standard MORK count
(exec (warmr_surp s045 spawn_block_count_query)
  (, (surp_block_req $block))
  (O (- (surp_block_req $block))
     (+ (surp_block_raw_sup $block 0))
     (pure
       (exec (warmr_surp s046 run_block_count_query)
         $query
         (O (count (surp_block_raw_sup $block $cnt) $cnt $query)
            (- (surp_block_raw_sup $block 0))))
       $query
       (indices_to_vars (cons , (' $block))))))

;; Store computed block support into shared support cache when SUPPORT_CACHE TRUE
(exec (warmr_surp s047 surp_block_cache_store)
  (, (surp_block_store_pend $scope $block)
     (surp_block_raw_sup $block $cnt))
  (O (+ (support_cache $scope complete_match (var 0) $block $cnt))
     (- (surp_block_store_pend $scope $block))))

;; Fan out block support to each (pattern, partition, block)
(exec (warmr_surp s048 deliver_block_support)
  (, (block $pattern $partition $block)
     (surp_block_raw_sup $block $cnt))
  (O (+ (block-support $pattern $partition $block $cnt))))

;; Resolve AUTO empirical support if requested
(exec (warmr_surp s048 deliver_auto_emp_support)
  (, (empirical-support $pattern AUTO)
     (surp_block_raw_sup $pattern $cnt))
  (O (- (empirical-support $pattern AUTO))
     (+ (empirical-support $pattern $cnt))))

(exec (warmr_surp s049 clean_surp_block_cache_scope)
  (, (surp_active_cache_scope $scope))
  (O (- (surp_active_cache_scope $scope))))

