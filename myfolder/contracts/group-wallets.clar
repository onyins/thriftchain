;; Group Wallets - Multi-signature treasury with dynamic contributions
;; Version: 1.0.0

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-WALLET-NOT-FOUND (err u201))
(define-constant ERR-INVALID-TIER (err u203))
(define-constant ERR-ALREADY-SIGNED (err u204))
(define-constant ERR-NOT-SIGNER (err u205))
(define-constant ERR-INVALID-AMOUNT (err u206))

;; Data Variables
(define-data-var wallet-counter uint u0)
(define-data-var tx-counter uint u0)

;; Maps
(define-map wallets
  { wallet-id: uint }
  {
    owner: principal,
    required-sigs: uint,
    is-active: bool
  }
)

(define-map signers
  { wallet-id: uint, signer: principal }
  { active: bool }
)

(define-map tiers
  { wallet-id: uint, tier: uint }
  { amount: uint }
)

(define-map members
  { wallet-id: uint, member: principal }
  { tier: uint, total: uint }
)

(define-map transactions
  { wallet-id: uint, tx-id: uint }
  {
    recipient: principal,
    amount: uint,
    sig-count: uint,
    executed: bool
  }
)

(define-map signatures
  { wallet-id: uint, tx-id: uint, signer: principal }
  { signed: bool }
)

;; Read-only functions
(define-read-only (get-wallet (wallet-id uint))
  (map-get? wallets { wallet-id: wallet-id })
)

(define-read-only (is-signer (wallet-id uint) (signer principal))
  (default-to false
    (get active (map-get? signers { wallet-id: wallet-id, signer: signer }))
  )
)

;; Create wallet
(define-public (create-wallet (required-sigs uint))
  (let ((wallet-id (+ (var-get wallet-counter) u1)))
    (map-set wallets
      { wallet-id: wallet-id }
      {
        owner: tx-sender,
        required-sigs: required-sigs,
        is-active: true
      }
    )
    (map-set signers
      { wallet-id: wallet-id, signer: tx-sender }
      { active: true }
    )
    (var-set wallet-counter wallet-id)
    (ok wallet-id)
  )
)

;; Add signer
(define-public (add-signer (wallet-id uint) (new-signer principal))
  (let ((wallet (unwrap! (get-wallet wallet-id) ERR-WALLET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get owner wallet)) ERR-NOT-AUTHORIZED)
    (map-set signers
      { wallet-id: wallet-id, signer: new-signer }
      { active: true }
    )
    (ok true)
  )
)

;; Create tier
(define-public (set-tier (wallet-id uint) (tier uint) (amount uint))
  (let ((wallet (unwrap! (get-wallet wallet-id) ERR-WALLET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get owner wallet)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (map-set tiers
      { wallet-id: wallet-id, tier: tier }
      { amount: amount }
    )
    (ok true)
  )
)

;; Contribute
(define-public (contribute (wallet-id uint) (tier uint))
  (let ((wallet (unwrap! (get-wallet wallet-id) ERR-WALLET-NOT-FOUND))
        (tier-data (unwrap! (map-get? tiers { wallet-id: wallet-id, tier: tier }) ERR-INVALID-TIER))
        (amount (get amount tier-data)))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (match (map-get? members { wallet-id: wallet-id, member: tx-sender })
      existing (map-set members
        { wallet-id: wallet-id, member: tx-sender }
        { tier: tier, total: (+ (get total existing) amount) })
      (map-set members
        { wallet-id: wallet-id, member: tx-sender }
        { tier: tier, total: amount })
    )
    (ok true)
  )
)

;; Propose withdrawal
(define-public (propose-tx (wallet-id uint) (recipient principal) (amount uint))
  (let ((wallet (unwrap! (get-wallet wallet-id) ERR-WALLET-NOT-FOUND))
        (tx-id (+ (var-get tx-counter) u1)))
    (asserts! (is-signer wallet-id tx-sender) ERR-NOT-SIGNER)
    (map-set transactions
      { wallet-id: wallet-id, tx-id: tx-id }
      { recipient: recipient, amount: amount, sig-count: u0, executed: false }
    )
    (var-set tx-counter tx-id)
    (ok tx-id)
  )
)

;; Sign transaction
(define-public (sign-tx (wallet-id uint) (tx-id uint))
  (let ((wallet (unwrap! (get-wallet wallet-id) ERR-WALLET-NOT-FOUND))
        (tx (unwrap! (map-get? transactions { wallet-id: wallet-id, tx-id: tx-id }) ERR-WALLET-NOT-FOUND)))
    (asserts! (is-signer wallet-id tx-sender) ERR-NOT-SIGNER)
    (asserts! (not (get executed tx)) ERR-NOT-AUTHORIZED)
    (asserts! (not (default-to false (get signed (map-get? signatures { wallet-id: wallet-id, tx-id: tx-id, signer: tx-sender })))) ERR-ALREADY-SIGNED)
    
    (map-set signatures
      { wallet-id: wallet-id, tx-id: tx-id, signer: tx-sender }
      { signed: true }
    )
    
    (let ((new-count (+ (get sig-count tx) u1)))
      (map-set transactions
        { wallet-id: wallet-id, tx-id: tx-id }
        (merge tx { sig-count: new-count })
      )
      
      (if (>= new-count (get required-sigs wallet))
        (begin
          (try! (as-contract (stx-transfer? (get amount tx) tx-sender (get recipient tx))))
          (map-set transactions
            { wallet-id: wallet-id, tx-id: tx-id }
            (merge tx { sig-count: new-count, executed: true })
          )
          (ok true)
        )
        (ok true)
      )
    )
  )
)