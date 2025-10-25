;; Energy Production Verifier Contract
;; Validates renewable energy generation data from certified IoT sources before issuing carbon credits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-invalid-data (err u202))
(define-constant err-already-verified (err u203))
(define-constant err-not-found (err u204))
(define-constant err-source-not-certified (err u205))
(define-constant err-invalid-energy-amount (err u206))
(define-constant err-verification-expired (err u207))
(define-constant err-invalid-timestamp (err u208))

;; Conversion constants (KWh to CO2 offset in grams)
(define-constant kwh-to-co2-offset u500)

;; Data Variables
(define-data-var verification-id-nonce uint u0)
(define-data-var contract-paused bool false)
(define-data-var min-energy-threshold uint u100) ;; Minimum KWh to verify
(define-data-var verification-expiry-blocks uint u144) ;; ~24 hours at 10 min blocks

;; Data Maps
(define-map certified-iot-sources principal bool)
(define-map authorized-verifiers principal bool)

(define-map energy-production-records
  uint
  {
    producer: principal,
    iot-source: principal,
    energy-kwh: uint,
    timestamp: uint,
    block-height: uint,
    location-hash: (buff 32),
    energy-type: (string-ascii 20),
    is-verified: bool,
    verified-by: (optional principal),
    verification-timestamp: (optional uint)
  }
)

(define-map producer-stats
  principal
  {
    total-energy-produced: uint,
    total-verifications: uint,
    total-credits-earned: uint,
    first-verification: uint,
    last-verification: uint
  }
)

(define-map verification-queue
  uint
  {
    submission-time: uint,
    priority: uint,
    status: (string-ascii 20)
  }
)

;; Read-only functions
(define-read-only (is-certified-source (source principal))
  (ok (default-to false (map-get? certified-iot-sources source)))
)

(define-read-only (is-authorized-verifier (verifier principal))
  (ok (default-to false (map-get? authorized-verifiers verifier)))
)

(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-verification-record (verification-id uint))
  (ok (map-get? energy-production-records verification-id))
)

(define-read-only (get-producer-stats (producer principal))
  (ok (map-get? producer-stats producer))
)

(define-read-only (get-min-energy-threshold)
  (ok (var-get min-energy-threshold))
)

(define-read-only (calculate-carbon-credits (energy-kwh uint))
  (ok (* energy-kwh kwh-to-co2-offset))
)

(define-read-only (get-verification-expiry)
  (ok (var-get verification-expiry-blocks))
)

(define-read-only (get-current-verification-id)
  (ok (var-get verification-id-nonce))
)

;; Private functions
(define-private (update-producer-stats (producer principal) (energy-kwh uint) (credits-earned uint))
  (let
    (
      (existing-stats (map-get? producer-stats producer))
    )
    (match existing-stats
      current-stats
      (begin
        (map-set producer-stats producer {
          total-energy-produced: (+ (get total-energy-produced current-stats) energy-kwh),
          total-verifications: (+ (get total-verifications current-stats) u1),
          total-credits-earned: (+ (get total-credits-earned current-stats) credits-earned),
          first-verification: (get first-verification current-stats),
          last-verification: burn-block-height
        })
        (ok true)
      )
      (begin
        (map-set producer-stats producer {
          total-energy-produced: energy-kwh,
          total-verifications: u1,
          total-credits-earned: credits-earned,
          first-verification: burn-block-height,
          last-verification: burn-block-height
        })
        (ok true)
      )
    )
  )
)

(define-private (is-verification-valid (timestamp uint))
  (let
    (
      (current-block burn-block-height)
      (expiry-blocks (var-get verification-expiry-blocks))
    )
    (<= timestamp (+ current-block expiry-blocks))
  )
)

;; Public functions
(define-public (submit-energy-production
  (energy-kwh uint)
  (iot-source principal)
  (location-hash (buff 32))
  (energy-type (string-ascii 20))
  (timestamp uint)
)
  (begin
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    (asserts! (default-to false (map-get? certified-iot-sources iot-source)) err-source-not-certified)
    (asserts! (>= energy-kwh (var-get min-energy-threshold)) err-invalid-energy-amount)
    (asserts! (<= timestamp burn-block-height) err-invalid-timestamp)
    
    (let
      (
        (new-verification-id (+ (var-get verification-id-nonce) u1))
      )
      
      ;; Store production record
      (map-set energy-production-records new-verification-id {
        producer: tx-sender,
        iot-source: iot-source,
        energy-kwh: energy-kwh,
        timestamp: timestamp,
        block-height: burn-block-height,
        location-hash: location-hash,
        energy-type: energy-type,
        is-verified: false,
        verified-by: none,
        verification-timestamp: none
      })
      
      ;; Add to verification queue
      (map-set verification-queue new-verification-id {
        submission-time: burn-block-height,
        priority: u1,
        status: "pending"
      })
      
      (var-set verification-id-nonce new-verification-id)
      
      (print {
        type: "energy-production-submitted",
        verification-id: new-verification-id,
        producer: tx-sender,
        energy-kwh: energy-kwh,
        iot-source: iot-source
      })
      
      (ok new-verification-id)
    )
  )
)

(define-public (verify-energy-production (verification-id uint))
  (let
    (
      (record (unwrap! (map-get? energy-production-records verification-id) err-not-found))
      (queue-entry (unwrap! (map-get? verification-queue verification-id) err-not-found))
    )
    
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    (asserts! (or (is-eq tx-sender contract-owner) (default-to false (map-get? authorized-verifiers tx-sender))) err-not-authorized)
    (asserts! (not (get is-verified record)) err-already-verified)
    (asserts! (is-verification-valid (get timestamp record)) err-verification-expired)
    
    (let
      (
        (energy-kwh (get energy-kwh record))
        (producer (get producer record))
        (carbon-credits (* energy-kwh kwh-to-co2-offset))
      )
      
      ;; Update verification record
      (map-set energy-production-records verification-id (merge record {
        is-verified: true,
        verified-by: (some tx-sender),
        verification-timestamp: (some burn-block-height)
      }))
      
      ;; Update queue status
      (map-set verification-queue verification-id (merge queue-entry {
        status: "verified"
      }))
      
      ;; Update producer stats
      (unwrap-panic (update-producer-stats producer energy-kwh carbon-credits))
      
      (print {
        type: "energy-production-verified",
        verification-id: verification-id,
        producer: producer,
        energy-kwh: energy-kwh,
        carbon-credits: carbon-credits,
        verified-by: tx-sender
      })
      
      (ok {credits: carbon-credits, producer: producer})
    )
  )
)

(define-public (reject-verification (verification-id uint) (reason (string-ascii 256)))
  (let
    (
      (record (unwrap! (map-get? energy-production-records verification-id) err-not-found))
      (queue-entry (unwrap! (map-get? verification-queue verification-id) err-not-found))
    )
    
    (asserts! (not (var-get contract-paused)) err-not-authorized)
    (asserts! (or (is-eq tx-sender contract-owner) (default-to false (map-get? authorized-verifiers tx-sender))) err-not-authorized)
    (asserts! (not (get is-verified record)) err-already-verified)
    
    ;; Update queue status
    (map-set verification-queue verification-id (merge queue-entry {
      status: "rejected"
    }))
    
    (print {
      type: "verification-rejected",
      verification-id: verification-id,
      producer: (get producer record),
      reason: reason,
      rejected-by: tx-sender
    })
    
    (ok true)
  )
)

;; Admin functions
(define-public (add-certified-source (source principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set certified-iot-sources source true)
    (print {type: "source-certified", source: source})
    (ok true)
  )
)

(define-public (remove-certified-source (source principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set certified-iot-sources source false)
    (print {type: "source-decertified", source: source})
    (ok true)
  )
)

(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-verifiers verifier true)
    (print {type: "verifier-added", verifier: verifier})
    (ok true)
  )
)

(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-verifiers verifier false)
    (print {type: "verifier-removed", verifier: verifier})
    (ok true)
  )
)

(define-public (set-min-energy-threshold (threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-energy-threshold threshold)
    (ok true)
  )
)

(define-public (set-verification-expiry (blocks uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set verification-expiry-blocks blocks)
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

;; title: energy-production-verifier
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

