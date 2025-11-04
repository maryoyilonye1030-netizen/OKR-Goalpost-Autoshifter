;; title: metric-relabeler
;; version: 1.0.0
;; summary: Renames failure metrics as 'learning leading indicators'
;; description: Manages the semantic relabeling of performance metrics to maintain
;;              positive narrative around goal achievement while preserving audit trail

;; Constants
;; Error codes for contract operations
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-METRIC-NOT-FOUND (err u101))
(define-constant ERR-METRIC-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-METRIC-ID (err u103))
(define-constant ERR-INVALID-NAME (err u104))
(define-constant ERR-RELABEL-LIMIT-REACHED (err u105))
(define-constant ERR-NO-RELABEL-HISTORY (err u106))

;; Contract owner for administrative functions
(define-constant CONTRACT-OWNER tx-sender)

;; Maximum number of relabels allowed per metric
(define-constant MAX-RELABELS-PER-METRIC u50)

;; Data Variables
;; Counter for generating unique metric IDs
(define-data-var metric-id-nonce uint u0)

;; Counter for total number of relabeling events
(define-data-var total-relabels uint u0)

;; Data Maps
;; Primary storage for metric information
(define-map metrics
  { metric-id: uint }
  {
    original-name: (string-ascii 100),
    current-label: (string-ascii 100),
    created-at: uint,
    created-by: principal,
    total-relabels: uint,
    is-active: bool
  }
)

;; Track relabeling history for audit trail
(define-map relabel-history
  { metric-id: uint, relabel-index: uint }
  {
    previous-label: (string-ascii 100),
    new-label: (string-ascii 100),
    relabeled-at: uint,
    relabeled-by: principal,
    reason: (string-ascii 200)
  }
)

;; Map original names to metric IDs for lookup
(define-map metric-name-index
  { name: (string-ascii 100) }
  { metric-id: uint }
)

;; Track metrics by creator
(define-map creator-metrics
  { creator: principal, index: uint }
  { metric-id: uint }
)

;; Track number of metrics per creator
(define-map creator-metric-count
  { creator: principal }
  { count: uint }
)

;; Public Functions

;; Create a new metric with original name
;; @param original-name: The initial name of the metric
;; @returns: The newly created metric ID
(define-public (create-metric (original-name (string-ascii 100)))
  (let
    (
      (new-metric-id (+ (var-get metric-id-nonce) u1))
      (creator tx-sender)
      (creator-count (default-to u0 (get count (map-get? creator-metric-count { creator: creator }))))
    )
    ;; Validate metric name is not empty
    (asserts! (> (len original-name) u0) ERR-INVALID-NAME)
    
    ;; Check if metric name already exists
    (asserts! (is-none (map-get? metric-name-index { name: original-name })) ERR-METRIC-ALREADY-EXISTS)
    
    ;; Store metric information
    (map-set metrics
      { metric-id: new-metric-id }
      {
        original-name: original-name,
        current-label: original-name,
        created-at: stacks-block-height,
        created-by: creator,
        total-relabels: u0,
        is-active: true
      }
    )
    
    ;; Index by name for quick lookup
    (map-set metric-name-index
      { name: original-name }
      { metric-id: new-metric-id }
    )
    
    ;; Track creator's metrics
    (map-set creator-metrics
      { creator: creator, index: creator-count }
      { metric-id: new-metric-id }
    )
    
    ;; Update creator metric count
    (map-set creator-metric-count
      { creator: creator }
      { count: (+ creator-count u1) }
    )
    
    ;; Increment metric ID nonce
    (var-set metric-id-nonce new-metric-id)
    
    (ok new-metric-id)
  )
)

;; Relabel an existing metric with new semantic interpretation
;; @param metric-id: The ID of the metric to relabel
;; @param new-label: The new label to apply
;; @param reason: Explanation for the relabeling
;; @returns: Success boolean
(define-public (relabel-metric (metric-id uint) (new-label (string-ascii 100)) (reason (string-ascii 200)))
  (let
    (
      (metric-data (unwrap! (map-get? metrics { metric-id: metric-id }) ERR-METRIC-NOT-FOUND))
      (current-relabel-count (get total-relabels metric-data))
      (previous-label (get current-label metric-data))
    )
    ;; Validate metric is active
    (asserts! (get is-active metric-data) ERR-METRIC-NOT-FOUND)
    
    ;; Validate new label is not empty
    (asserts! (> (len new-label) u0) ERR-INVALID-NAME)
    
    ;; Check relabel limit
    (asserts! (< current-relabel-count MAX-RELABELS-PER-METRIC) ERR-RELABEL-LIMIT-REACHED)
    
    ;; Store relabel history
    (map-set relabel-history
      { metric-id: metric-id, relabel-index: current-relabel-count }
      {
        previous-label: previous-label,
        new-label: new-label,
        relabeled-at: stacks-block-height,
        relabeled-by: tx-sender,
        reason: reason
      }
    )
    
    ;; Update metric with new label
    (map-set metrics
      { metric-id: metric-id }
      (merge metric-data {
        current-label: new-label,
        total-relabels: (+ current-relabel-count u1)
      })
    )
    
    ;; Increment global relabel counter
    (var-set total-relabels (+ (var-get total-relabels) u1))
    
    (ok true)
  )
)

;; Deactivate a metric (admin only)
;; @param metric-id: The ID of the metric to deactivate
;; @returns: Success boolean
(define-public (deactivate-metric (metric-id uint))
  (let
    (
      (metric-data (unwrap! (map-get? metrics { metric-id: metric-id }) ERR-METRIC-NOT-FOUND))
    )
    ;; Only contract owner can deactivate
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    ;; Update metric status
    (map-set metrics
      { metric-id: metric-id }
      (merge metric-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get metric information by ID
;; @param metric-id: The metric ID to query
;; @returns: Metric data or none
(define-read-only (get-metric-info (metric-id uint))
  (map-get? metrics { metric-id: metric-id })
)

;; Get metric ID by original name
;; @param name: The original metric name
;; @returns: Metric ID or none
(define-read-only (get-metric-by-name (name (string-ascii 100)))
  (map-get? metric-name-index { name: name })
)

;; Get specific relabel history entry
;; @param metric-id: The metric ID
;; @param relabel-index: The relabel event index
;; @returns: Relabel history data or none
(define-read-only (get-relabel-history (metric-id uint) (relabel-index uint))
  (map-get? relabel-history { metric-id: metric-id, relabel-index: relabel-index })
)

;; Get total number of metrics created
;; @returns: Total metric count
(define-read-only (get-total-metrics)
  (ok (var-get metric-id-nonce))
)

;; Get total number of relabeling events
;; @returns: Total relabel count
(define-read-only (get-total-relabels)
  (ok (var-get total-relabels))
)

;; Get number of metrics created by a specific principal
;; @param creator: The principal to query
;; @returns: Metric count for creator
(define-read-only (get-creator-metric-count (creator principal))
  (ok (default-to u0 (get count (map-get? creator-metric-count { creator: creator }))))
)

;; Get metric ID for a creator at specific index
;; @param creator: The principal who created the metric
;; @param index: The index in creator's metric list
;; @returns: Metric ID or none
(define-read-only (get-creator-metric-at-index (creator principal) (index uint))
  (map-get? creator-metrics { creator: creator, index: index })
)

;; Check if a metric has been relabeled
;; @param metric-id: The metric ID to check
;; @returns: True if metric has been relabeled
(define-read-only (has-been-relabeled (metric-id uint))
  (match (map-get? metrics { metric-id: metric-id })
    metric-data (ok (> (get total-relabels metric-data) u0))
    ERR-METRIC-NOT-FOUND
  )
)

;; Get the contract owner
;; @returns: Contract owner principal
(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)
