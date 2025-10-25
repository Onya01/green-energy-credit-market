;; Carbon Credit Token Contract
;; Manages tradeable carbon credit tokens where each token represents verified CO2 offsets

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-not-found (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-invalid-recipient (err u107))

;; Data Variables
(define-data-var token-name (string-ascii 32) "Carbon Credit Token")
(define-data-var token-symbol (string-ascii 10) "CCT")
(define-data-var token-decimals uint u6)
(define-data-var total-supply uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map balances principal uint)
(define-map allowances {owner: principal, spender: principal} uint)
(define-map authorized-minters principal bool)
(define-map credit-metadata
  uint
  {
    issuer: principal,
    issue-date: uint,
    co2-offset: uint,
    verification-source: (string-ascii 256),
    is-retired: bool
  }
)
(define-map token-uri uint (string-ascii 256))

;; Counter for credit IDs
(define-data-var credit-id-nonce uint u0)

;; Read-only functions
(define-read-only (get-name)
  (ok (var-get token-name))
)

(define-read-only (get-symbol)
  (ok (var-get token-symbol))
)

(define-read-only (get-decimals)
  (ok (var-get token-decimals))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-read-only (get-balance (account principal))
  (ok (default-to u0 (map-get? balances account)))
)

(define-read-only (get-allowance (owner principal) (spender principal))
  (ok (default-to u0 (map-get? allowances {owner: owner, spender: spender})))
)

(define-read-only (is-minter (account principal))
  (ok (default-to false (map-get? authorized-minters account)))
)

(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-credit-metadata (credit-id uint))
  (ok (map-get? credit-metadata credit-id))
)

(define-read-only (get-token-uri (credit-id uint))
  (ok (map-get? token-uri credit-id))
)

;; Private functions
(define-private (add-balance (account principal) (amount uint))
  (let ((current-balance (default-to u0 (map-get? balances account))))
    (begin
      (map-set balances account (+ current-balance amount))
      true
    )
  )
)

(define-private (subtract-balance (account principal) (amount uint))
  (let ((current-balance (default-to u0 (map-get? balances account))))
    (if (>= current-balance amount)
      (begin
        (map-set balances account (- current-balance amount))
        true
      )
      false
    )
  )
)

;; Public functions
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    (asserts! (is-eq tx-sender sender) err-not-authorized)
    (asserts! (not (is-eq recipient sender)) err-invalid-recipient)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (subtract-balance sender amount) err-insufficient-balance)
    
    (add-balance recipient amount)
    
    (print {
      type: "transfer",
      sender: sender,
      recipient: recipient,
      amount: amount,
      memo: memo
    })
    
    (ok true)
  )
)

(define-public (mint (amount uint) (recipient principal) (co2-offset uint) (verification-source (string-ascii 256)))
  (begin
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    (asserts! (or (is-eq tx-sender contract-owner) (default-to false (map-get? authorized-minters tx-sender))) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    (let
      (
        (new-credit-id (+ (var-get credit-id-nonce) u1))
        (current-supply (var-get total-supply))
      )
      
      ;; Mint tokens
      (add-balance recipient amount)
      (var-set total-supply (+ current-supply amount))
      
      ;; Store credit metadata
      (map-set credit-metadata new-credit-id {
        issuer: tx-sender,
        issue-date: burn-block-height,
        co2-offset: co2-offset,
        verification-source: verification-source,
        is-retired: false
      })
      
      (var-set credit-id-nonce new-credit-id)
      
      (print {
        type: "mint",
        recipient: recipient,
        amount: amount,
        credit-id: new-credit-id,
        co2-offset: co2-offset
      })
      
      (ok new-credit-id)
    )
  )
)

(define-public (retire-credit (credit-id uint) (amount uint))
  (let
    (
      (metadata (unwrap! (map-get? credit-metadata credit-id) err-not-found))
      (sender-balance (default-to u0 (map-get? balances tx-sender)))
    )
    
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    (asserts! (not (get is-retired metadata)) err-not-authorized)
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    (asserts! (subtract-balance tx-sender amount) err-insufficient-balance)
    
    ;; Update supply
    (var-set total-supply (- (var-get total-supply) amount))
    
    ;; Mark credit as retired
    (map-set credit-metadata credit-id (merge metadata {is-retired: true}))
    
    (print {
      type: "retire",
      account: tx-sender,
      credit-id: credit-id,
      amount: amount
    })
    
    (ok true)
  )
)

(define-public (approve (spender principal) (amount uint))
  (begin
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    (asserts! (not (is-eq spender tx-sender)) err-invalid-recipient)
    
    (map-set allowances {owner: tx-sender, spender: spender} amount)
    
    (print {
      type: "approve",
      owner: tx-sender,
      spender: spender,
      amount: amount
    })
    
    (ok true)
  )
)

(define-public (transfer-from (amount uint) (owner principal) (recipient principal))
  (let
    (
      (current-allowance (default-to u0 (map-get? allowances {owner: owner, spender: tx-sender})))
    )
    
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    (asserts! (>= current-allowance amount) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (subtract-balance owner amount) err-insufficient-balance)
    
    ;; Update allowance
    (map-set allowances {owner: owner, spender: tx-sender} (- current-allowance amount))
    
    ;; Transfer tokens
    (add-balance recipient amount)
    
    (print {
      type: "transfer-from",
      owner: owner,
      spender: tx-sender,
      recipient: recipient,
      amount: amount
    })
    
    (ok true)
  )
)

;; Admin functions
(define-public (add-minter (minter principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-minters minter true)
    (ok true)
  )
)

(define-public (remove-minter (minter principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-minters minter false)
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (set-token-uri (credit-id uint) (uri (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set token-uri credit-id uri)
    (ok true)
  )
)

;; title: carbon-credit-token
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

