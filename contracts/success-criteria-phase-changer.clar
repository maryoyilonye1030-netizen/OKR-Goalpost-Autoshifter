;; title: success-criteria-phase-changer
;; version: 1.0.0
;; summary: Slides targets into Q+1 subtly
;; description: Manages the dynamic adjustment of success criteria timelines,
;;              enabling flexible goal management while maintaining transparency

;; Constants
;; Error codes for contract operations
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-CRITERIA-NOT-FOUND (err u201))
(define-constant ERR-CRITERIA-ALREADY-EXISTS (err u202))
(define-constant ERR-INVALID-CRITERIA-ID (err u203))
(define-constant ERR-INVALID-QUARTER (err u204))
(define-constant ERR-INVALID-TARGET (err u205))
(define-constant ERR-PHASE-SHIFT-LIMIT-REACHED (err u206))
(define-constant ERR-CANNOT-SHIFT-BACKWARD (err u207))
(define-constant ERR-INVALID-DESCRIPTION (err u208))

;; Contract owner for administrative functions
(define-constant CONTRACT-OWNER tx-sender)

;; Maximum number of phase shifts allowed per criteria
(define-constant MAX-PHASE-SHIFTS u25)

;; Maximum quarter value (representing quarters in future)
(define-constant MAX-QUARTER-VALUE u100)

;; Data Variables
;; Counter for generating unique criteria IDs
(define-data-var criteria-id-nonce uint u0)

;; Counter for total number of phase shift events
(define-data-var total-phase-shifts uint u0)

;; Current quarter tracking (can be updated by owner)
(define-data-var current-quarter uint u1)

;; Data Maps
;; Primary storage for success criteria information
(define-map success-criteria
  { criteria-id: uint }
  {
    description: (string-ascii 200),
    original-quarter: uint,
    current-quarter: uint,
    target-value: uint,
    created-at: uint,
    created-by: principal,
    total-phase-shifts: uint,
    is-active: bool,
    is-achieved: bool
  }
)

;; Track phase shift history for audit trail
(define-map phase-shift-history
  { criteria-id: uint, shift-index: uint }
  {
    previous-quarter: uint,
    new-quarter: uint,
    shifted-at: uint,
    shifted-by: principal,
    justification: (string-ascii 200)
  }
)

;; Index criteria by quarter for easy lookup
(define-map quarter-criteria-index
  { quarter: uint, index: uint }
  { criteria-id: uint }
)

;; Track number of criteria per quarter
(define-map quarter-criteria-count
  { quarter: uint }
  { count: uint }
)

;; Track criteria by creator
(define-map creator-criteria
  { creator: principal, index: uint }
  { criteria-id: uint }
)

;; Track number of criteria per creator
(define-map creator-criteria-count
  { creator: principal }
  { count: uint }
)

;; Public Functions

;; Create new success criteria with target quarter
;; @param description: Description of the success criteria
;; @param target-quarter: The quarter when criteria should be achieved
;; @param target-value: Numeric target value for the criteria
;; @returns: The newly created criteria ID
(define-public (create-criteria (description (string-ascii 200)) (target-quarter uint) (target-value uint))
  (let
    (
      (new-criteria-id (+ (var-get criteria-id-nonce) u1))
      (creator tx-sender)
      (creator-count (default-to u0 (get count (map-get? creator-criteria-count { creator: creator }))))
      (quarter-count (default-to u0 (get count (map-get? quarter-criteria-count { quarter: target-quarter }))))
    )
    ;; Validate description is not empty
    (asserts! (> (len description) u0) ERR-INVALID-DESCRIPTION)
    
    ;; Validate quarter is within reasonable bounds
    (asserts! (and (> target-quarter u0) (<= target-quarter MAX-QUARTER-VALUE)) ERR-INVALID-QUARTER)
    
    ;; Validate target value
    (asserts! (> target-value u0) ERR-INVALID-TARGET)
    
    ;; Store criteria information
    (map-set success-criteria
      { criteria-id: new-criteria-id }
      {
        description: description,
        original-quarter: target-quarter,
        current-quarter: target-quarter,
        target-value: target-value,
        created-at: stacks-block-height,
        created-by: creator,
        total-phase-shifts: u0,
        is-active: true,
        is-achieved: false
      }
    )
    
    ;; Index by quarter for quick lookup
    (map-set quarter-criteria-index
      { quarter: target-quarter, index: quarter-count }
      { criteria-id: new-criteria-id }
    )
    
    ;; Update quarter criteria count
    (map-set quarter-criteria-count
      { quarter: target-quarter }
      { count: (+ quarter-count u1) }
    )
    
    ;; Track creator's criteria
    (map-set creator-criteria
      { creator: creator, index: creator-count }
      { criteria-id: new-criteria-id }
    )
    
    ;; Update creator criteria count
    (map-set creator-criteria-count
      { creator: creator }
      { count: (+ creator-count u1) }
    )
    
    ;; Increment criteria ID nonce
    (var-set criteria-id-nonce new-criteria-id)
    
    (ok new-criteria-id)
  )
)

;; Phase shift criteria to a future quarter
;; @param criteria-id: The ID of the criteria to shift
;; @param new-quarter: The new target quarter
;; @param justification: Reason for the phase shift
;; @returns: Success boolean
(define-public (phase-shift-criteria (criteria-id uint) (new-quarter uint) (justification (string-ascii 200)))
  (let
    (
      (criteria-data (unwrap! (map-get? success-criteria { criteria-id: criteria-id }) ERR-CRITERIA-NOT-FOUND))
      (current-shift-count (get total-phase-shifts criteria-data))
      (previous-quarter (get current-quarter criteria-data))
      (new-quarter-count (default-to u0 (get count (map-get? quarter-criteria-count { quarter: new-quarter }))))
    )
    ;; Validate criteria is active
    (asserts! (get is-active criteria-data) ERR-CRITERIA-NOT-FOUND)
    
    ;; Validate criteria is not already achieved
    (asserts! (not (get is-achieved criteria-data)) ERR-NOT-AUTHORIZED)
    
    ;; Validate new quarter is in the future
    (asserts! (> new-quarter previous-quarter) ERR-CANNOT-SHIFT-BACKWARD)
    
    ;; Validate quarter is within reasonable bounds
    (asserts! (<= new-quarter MAX-QUARTER-VALUE) ERR-INVALID-QUARTER)
    
    ;; Check phase shift limit
    (asserts! (< current-shift-count MAX-PHASE-SHIFTS) ERR-PHASE-SHIFT-LIMIT-REACHED)
    
    ;; Store phase shift history
    (map-set phase-shift-history
      { criteria-id: criteria-id, shift-index: current-shift-count }
      {
        previous-quarter: previous-quarter,
        new-quarter: new-quarter,
        shifted-at: stacks-block-height,
        shifted-by: tx-sender,
        justification: justification
      }
    )
    
    ;; Update criteria with new quarter
    (map-set success-criteria
      { criteria-id: criteria-id }
      (merge criteria-data {
        current-quarter: new-quarter,
        total-phase-shifts: (+ current-shift-count u1)
      })
    )
    
    ;; Index under new quarter
    (map-set quarter-criteria-index
      { quarter: new-quarter, index: new-quarter-count }
      { criteria-id: criteria-id }
    )
    
    ;; Update new quarter count
    (map-set quarter-criteria-count
      { quarter: new-quarter }
      { count: (+ new-quarter-count u1) }
    )
    
    ;; Increment global phase shift counter
    (var-set total-phase-shifts (+ (var-get total-phase-shifts) u1))
    
    (ok true)
  )
)

;; Mark criteria as achieved
;; @param criteria-id: The ID of the criteria to mark as achieved
;; @returns: Success boolean
(define-public (mark-criteria-achieved (criteria-id uint))
  (let
    (
      (criteria-data (unwrap! (map-get? success-criteria { criteria-id: criteria-id }) ERR-CRITERIA-NOT-FOUND))
    )
    ;; Only creator or contract owner can mark as achieved
    (asserts! (or (is-eq tx-sender (get created-by criteria-data)) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    
    ;; Validate criteria is active
    (asserts! (get is-active criteria-data) ERR-CRITERIA-NOT-FOUND)
    
    ;; Update criteria achievement status
    (map-set success-criteria
      { criteria-id: criteria-id }
      (merge criteria-data { is-achieved: true })
    )
    
    (ok true)
  )
)

;; Deactivate criteria (admin only)
;; @param criteria-id: The ID of the criteria to deactivate
;; @returns: Success boolean
(define-public (deactivate-criteria (criteria-id uint))
  (let
    (
      (criteria-data (unwrap! (map-get? success-criteria { criteria-id: criteria-id }) ERR-CRITERIA-NOT-FOUND))
    )
    ;; Only contract owner can deactivate
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    ;; Update criteria status
    (map-set success-criteria
      { criteria-id: criteria-id }
      (merge criteria-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Update current quarter (admin only)
;; @param new-quarter: The new current quarter value
;; @returns: Success boolean
(define-public (update-current-quarter (new-quarter uint))
  (begin
    ;; Only contract owner can update current quarter
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    ;; Validate quarter value
    (asserts! (> new-quarter u0) ERR-INVALID-QUARTER)
    
    ;; Update current quarter
    (var-set current-quarter new-quarter)
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get criteria information by ID
;; @param criteria-id: The criteria ID to query
;; @returns: Criteria data or none
(define-read-only (get-criteria-info (criteria-id uint))
  (map-get? success-criteria { criteria-id: criteria-id })
)

;; Get specific phase shift history entry
;; @param criteria-id: The criteria ID
;; @param shift-index: The phase shift event index
;; @returns: Phase shift history data or none
(define-read-only (get-phase-shift-history (criteria-id uint) (shift-index uint))
  (map-get? phase-shift-history { criteria-id: criteria-id, shift-index: shift-index })
)

;; Get total number of criteria created
;; @returns: Total criteria count
(define-read-only (get-total-criteria)
  (ok (var-get criteria-id-nonce))
)

;; Get total number of phase shift events
;; @returns: Total phase shift count
(define-read-only (get-total-phase-shifts)
  (ok (var-get total-phase-shifts))
)

;; Get current quarter
;; @returns: Current quarter value
(define-read-only (get-current-quarter)
  (ok (var-get current-quarter))
)

;; Get number of criteria in a specific quarter
;; @param quarter: The quarter to query
;; @returns: Criteria count for quarter
(define-read-only (get-quarter-criteria-count (quarter uint))
  (ok (default-to u0 (get count (map-get? quarter-criteria-count { quarter: quarter }))))
)

;; Get criteria ID at specific index for a quarter
;; @param quarter: The target quarter
;; @param index: The index in quarter's criteria list
;; @returns: Criteria ID or none
(define-read-only (get-quarter-criteria-at-index (quarter uint) (index uint))
  (map-get? quarter-criteria-index { quarter: quarter, index: index })
)

;; Get number of criteria created by a specific principal
;; @param creator: The principal to query
;; @returns: Criteria count for creator
(define-read-only (get-creator-criteria-count (creator principal))
  (ok (default-to u0 (get count (map-get? creator-criteria-count { creator: creator }))))
)

;; Get criteria ID for a creator at specific index
;; @param creator: The principal who created the criteria
;; @param index: The index in creator's criteria list
;; @returns: Criteria ID or none
(define-read-only (get-creator-criteria-at-index (creator principal) (index uint))
  (map-get? creator-criteria { creator: creator, index: index })
)

;; Check if criteria has been phase shifted
;; @param criteria-id: The criteria ID to check
;; @returns: True if criteria has been phase shifted
(define-read-only (has-been-phase-shifted (criteria-id uint))
  (match (map-get? success-criteria { criteria-id: criteria-id })
    criteria-data (ok (> (get total-phase-shifts criteria-data) u0))
    ERR-CRITERIA-NOT-FOUND
  )
)

;; Check if criteria is overdue (current quarter > criteria quarter)
;; @param criteria-id: The criteria ID to check
;; @returns: True if criteria is overdue
(define-read-only (is-criteria-overdue (criteria-id uint))
  (match (map-get? success-criteria { criteria-id: criteria-id })
    criteria-data (ok (> (var-get current-quarter) (get current-quarter criteria-data)))
    ERR-CRITERIA-NOT-FOUND
  )
)

;; Get the contract owner
;; @returns: Contract owner principal
(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)
