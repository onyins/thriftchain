;; ThriftChain - Digital Ajo/Esusu Rotational Contribution Engine
;; Version: 1.0.0

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-GROUP-NOT-FOUND (err u102))
(define-constant ERR-MEMBER-NOT-FOUND (err u103))
(define-constant ERR-GROUP-FULL (err u104))
(define-constant ERR-ALREADY-CONTRIBUTED (err u105))
(define-constant ERR-NOT-MEMBER (err u106))
(define-constant ERR-GROUP-INACTIVE (err u107))

;; Data Variables
(define-data-var group-counter uint u0)

;; Maps
(define-map groups
  { group-id: uint }
  {
    creator: principal,
    contribution-amount: uint,
    max-members: uint,
    current-members: uint,
    current-round: uint,
    is-active: bool
  }
)

(define-map group-members
  { group-id: uint, member: principal }
  {
    position: uint,
    has-received: bool,
    joined-round: uint
  }
)

(define-map contributions
  { group-id: uint, round: uint, member: principal }
  { contributed: bool }
)

(define-map payouts
  { group-id: uint, round: uint }
  { recipient: principal, amount: uint }
)

;; Read-only functions
(define-read-only (get-group (group-id uint))
  (map-get? groups { group-id: group-id })
)

(define-read-only (get-member (group-id uint) (member principal))
  (map-get? group-members { group-id: group-id, member: member })
)

(define-read-only (has-contributed (group-id uint) (round uint) (member principal))
  (default-to false 
    (get contributed (map-get? contributions { group-id: group-id, round: round, member: member }))
  )
)

;; Private functions
(define-private (is-group-member (group-id uint) (member principal))
  (is-some (map-get? group-members { group-id: group-id, member: member }))
)

(define-private (get-round-recipient (group-id uint) (round uint))
  (let ((group-data (unwrap-panic (get-group group-id))))
    ;; Simple fixed rotation: recipient position = round % max-members
    (let ((recipient-position (mod round (get max-members group-data))))
      ;; Find member with this position (simplified)
      tx-sender ;; In real implementation, would iterate through members
    )
  )
)

;; Public functions

;; Create new thrift group
(define-public (create-group (contribution-amount uint) (max-members uint))
  (let ((group-id (+ (var-get group-counter) u1)))
    (asserts! (> contribution-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (and (>= max-members u3) (<= max-members u20)) ERR-INVALID-AMOUNT)
    
    (map-set groups
      { group-id: group-id }
      {
        creator: tx-sender,
        contribution-amount: contribution-amount,
        max-members: max-members,
        current-members: u0,
        current-round: u0,
        is-active: false
      }
    )
    (var-set group-counter group-id)
    (ok group-id)
  )
)

;; Join existing group
(define-public (join-group (group-id uint))
  (let ((group-data (unwrap! (get-group group-id) ERR-GROUP-NOT-FOUND)))
    (asserts! (not (is-group-member group-id tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (< (get current-members group-data) (get max-members group-data)) ERR-GROUP-FULL)
    
    (let ((new-position (get current-members group-data))
          (new-member-count (+ (get current-members group-data) u1)))
      
      (map-set group-members
        { group-id: group-id, member: tx-sender }
        {
          position: new-position,
          has-received: false,
          joined-round: u0
        }
      )
      
      (map-set groups
        { group-id: group-id }
        (merge group-data { current-members: new-member-count })
      )
      
      ;; Activate group when full
      (if (is-eq new-member-count (get max-members group-data))
        (map-set groups
          { group-id: group-id }
          (merge group-data { 
            current-members: new-member-count,
            is-active: true,
            current-round: u1
          })
        )
        true
      )
      
      (ok true)
    )
  )
)

;; Make contribution
(define-public (contribute (group-id uint))
  (let ((group-data (unwrap! (get-group group-id) ERR-GROUP-NOT-FOUND)))
    (asserts! (get is-active group-data) ERR-GROUP-INACTIVE)
    (asserts! (is-group-member group-id tx-sender) ERR-NOT-MEMBER)
    (asserts! (not (has-contributed group-id (get current-round group-data) tx-sender)) ERR-ALREADY-CONTRIBUTED)
    
    (let ((amount (get contribution-amount group-data))
          (current-round (get current-round group-data)))
      
      ;; Transfer STX to contract
      (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
      
      ;; Record contribution
      (map-set contributions
        { group-id: group-id, round: current-round, member: tx-sender }
        { contributed: true }
      )
      
      (ok true)
    )
  )
)

;; Process round payout
(define-public (process-payout (group-id uint))
  (let ((group-data (unwrap! (get-group group-id) ERR-GROUP-NOT-FOUND)))
    (asserts! (get is-active group-data) ERR-GROUP-INACTIVE)
    (asserts! (or (is-eq tx-sender (get creator group-data)) (is-group-member group-id tx-sender)) ERR-NOT-AUTHORIZED)
    
    (let ((current-round (get current-round group-data))
          (total-payout (* (get contribution-amount group-data) (get max-members group-data)))
          (recipient (get-round-recipient group-id current-round)))
      
      ;; Transfer payout to recipient
      (try! (as-contract (stx-transfer? total-payout tx-sender recipient)))
      
      ;; Record payout
      (map-set payouts
        { group-id: group-id, round: current-round }
        { recipient: recipient, amount: total-payout }
      )
      
      ;; Update recipient status
      (match (get-member group-id recipient)
        member-data
        (map-set group-members
          { group-id: group-id, member: recipient }
          (merge member-data { has-received: true })
        )
        false
      )
      
      ;; Advance round or end group
      (let ((next-round (+ current-round u1)))
        (if (<= next-round (get max-members group-data))
          (map-set groups
            { group-id: group-id }
            (merge group-data { current-round: next-round })
          )
          (map-set groups
            { group-id: group-id }
            (merge group-data { is-active: false })
          )
        )
      )
      
      (ok recipient)
    )
  )
)

;; Get group status
(define-read-only (get-group-status (group-id uint))
  (match (get-group group-id)
    group-data
    (ok {
      active: (get is-active group-data),
      round: (get current-round group-data),
      members: (get current-members group-data),
      max-members: (get max-members group-data),
      contribution: (get contribution-amount group-data)
    })
    ERR-GROUP-NOT-FOUND
  )
)