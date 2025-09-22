;; Gateway Pro - Decentralized API Marketplace with Reputation System
;; Built on Stacks blockchain using Clarity

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-API-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u102))
(define-constant ERR-INVALID-RATING (err u103))
(define-constant ERR-ALREADY-RATED (err u104))
(define-constant ERR-INVALID-PARAMS (err u105))

;; Data Variables
(define-data-var next-api-id uint u1)
(define-data-var platform-fee-rate uint u250) ;; 2.5% in basis points

;; Data Maps
(define-map apis
  { api-id: uint }
  {
    provider: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    endpoint: (string-ascii 128),
    price-per-call: uint,
    category: (string-ascii 32),
    is-active: bool,
    created-at: uint
  }
)

(define-map api-stats
  { api-id: uint }
  {
    total-calls: uint,
    total-revenue: uint,
    rating-sum: uint,
    rating-count: uint,
    uptime-score: uint,
    response-time-avg: uint
  }
)

(define-map provider-reputation
  { provider: principal }
  {
    total-apis: uint,
    total-calls: uint,
    total-revenue: uint,
    reputation-score: uint,
    reliability-score: uint,
    quality-score: uint,
    joined-at: uint
  }
)

(define-map api-ratings
  { api-id: uint, rater: principal }
  {
    rating: uint,
    comment: (string-ascii 256),
    timestamp: uint
  }
)

(define-map api-usage
  { api-id: uint, user: principal }
  {
    total-calls: uint,
    total-paid: uint,
    last-call: uint
  }
)

;; Helper Functions
(define-private (min-uint (a uint) (b uint))
  (if (<= a b) a b)
)

(define-private (calculate-reputation-score (total-calls uint) (rating-sum uint) (rating-count uint) (uptime-score uint))
  (if (is-eq rating-count u0)
    u0
    (let ((avg-rating (/ (* rating-sum u100) rating-count))
          (call-weight (min-uint u100 (/ total-calls u10)))
          (uptime-weight (/ uptime-score u100)))
      (/ (+ (* avg-rating u40) (* call-weight u30) (* uptime-weight u30)) u100)
    )
  )
)

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-rate)) u10000)
)

;; Public Functions

;; Register a new API
(define-public (register-api 
  (name (string-ascii 64))
  (description (string-ascii 256))
  (endpoint (string-ascii 128))
  (price-per-call uint)
  (category (string-ascii 32)))
  (let ((api-id (var-get next-api-id)))
    (map-set apis
      { api-id: api-id }
      {
        provider: tx-sender,
        name: name,
        description: description,
        endpoint: endpoint,
        price-per-call: price-per-call,
        category: category,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    (map-set api-stats
      { api-id: api-id }
      {
        total-calls: u0,
        total-revenue: u0,
        rating-sum: u0,
        rating-count: u0,
        uptime-score: u100,
        response-time-avg: u0
      }
    )
    ;; Update provider reputation
    (match (map-get? provider-reputation { provider: tx-sender })
      existing-rep (map-set provider-reputation
        { provider: tx-sender }
        (merge existing-rep { total-apis: (+ (get total-apis existing-rep) u1) })
      )
      (map-set provider-reputation
        { provider: tx-sender }
        {
          total-apis: u1,
          total-calls: u0,
          total-revenue: u0,
          reputation-score: u0,
          reliability-score: u100,
          quality-score: u0,
          joined-at: stacks-block-height
        }
      )
    )
    (var-set next-api-id (+ api-id u1))
    (ok api-id)
  )
)

;; Purchase API call
(define-public (purchase-api-call (api-id uint))
  (match (map-get? apis { api-id: api-id })
    api-info
    (if (get is-active api-info)
      (let ((call-price (get price-per-call api-info))
            (platform-fee (calculate-platform-fee call-price))
            (provider-payment (- call-price platform-fee)))
        (try! (stx-transfer? call-price tx-sender (as-contract tx-sender)))
        (try! (as-contract (stx-transfer? provider-payment tx-sender (get provider api-info))))
        
        ;; Update API stats
        (match (map-get? api-stats { api-id: api-id })
          current-stats
          (map-set api-stats
            { api-id: api-id }
            (merge current-stats {
              total-calls: (+ (get total-calls current-stats) u1),
              total-revenue: (+ (get total-revenue current-stats) call-price)
            })
          )
          false
        )
        
        ;; Update user usage
        (match (map-get? api-usage { api-id: api-id, user: tx-sender })
          current-usage
          (map-set api-usage
            { api-id: api-id, user: tx-sender }
            (merge current-usage {
              total-calls: (+ (get total-calls current-usage) u1),
              total-paid: (+ (get total-paid current-usage) call-price),
              last-call: stacks-block-height
            })
          )
          (map-set api-usage
            { api-id: api-id, user: tx-sender }
            {
              total-calls: u1,
              total-paid: call-price,
              last-call: stacks-block-height
            }
          )
        )
        
        ;; Update provider reputation
        (match (map-get? provider-reputation { provider: (get provider api-info) })
          current-rep
          (map-set provider-reputation
            { provider: (get provider api-info) }
            (merge current-rep {
              total-calls: (+ (get total-calls current-rep) u1),
              total-revenue: (+ (get total-revenue current-rep) call-price)
            })
          )
          false
        )
        
        (ok true)
      )
      ERR-API-NOT-FOUND
    )
    ERR-API-NOT-FOUND
  )
)

;; Rate an API
(define-public (rate-api (api-id uint) (rating uint) (comment (string-ascii 256)))
  (if (and (>= rating u1) (<= rating u5))
    (match (map-get? apis { api-id: api-id })
      api-info
      (match (map-get? api-usage { api-id: api-id, user: tx-sender })
        usage-info
        (if (> (get total-calls usage-info) u0)
          (match (map-get? api-ratings { api-id: api-id, rater: tx-sender })
            existing-rating ERR-ALREADY-RATED
            (begin
              (map-set api-ratings
                { api-id: api-id, rater: tx-sender }
                {
                  rating: rating,
                  comment: comment,
                  timestamp: stacks-block-height
                }
              )
              ;; Update API stats
              (match (map-get? api-stats { api-id: api-id })
                current-stats
                (let ((new-rating-sum (+ (get rating-sum current-stats) rating))
                      (new-rating-count (+ (get rating-count current-stats) u1)))
                  (map-set api-stats
                    { api-id: api-id }
                    (merge current-stats {
                      rating-sum: new-rating-sum,
                      rating-count: new-rating-count
                    })
                  )
                  ;; Update provider reputation score
                  (match (map-get? provider-reputation { provider: (get provider api-info) })
                    current-rep
                    (let ((total-calls (get total-calls current-stats))
                          (uptime-score (get uptime-score current-stats))
                          (new-rep-score (calculate-reputation-score total-calls new-rating-sum new-rating-count uptime-score)))
                      (map-set provider-reputation
                        { provider: (get provider api-info) }
                        (merge current-rep {
                          reputation-score: new-rep-score,
                          quality-score: (/ (* new-rating-sum u100) new-rating-count)
                        })
                      )
                    )
                    false
                  )
                )
                false
              )
              (ok true)
            )
          )
          ERR-UNAUTHORIZED
        )
        ERR-UNAUTHORIZED
      )
      ERR-API-NOT-FOUND
    )
    ERR-INVALID-RATING
  )
)

;; Update API quality metrics (for providers)
(define-public (update-quality-metrics (api-id uint) (uptime-score uint) (avg-response-time uint))
  (match (map-get? apis { api-id: api-id })
    api-info
    (if (is-eq tx-sender (get provider api-info))
      (if (and (<= uptime-score u100) (> avg-response-time u0))
        (begin
          (match (map-get? api-stats { api-id: api-id })
            current-stats
            (map-set api-stats
              { api-id: api-id }
              (merge current-stats {
                uptime-score: uptime-score,
                response-time-avg: avg-response-time
              })
            )
            false
          )
          ;; Update provider reliability score
          (match (map-get? provider-reputation { provider: tx-sender })
            current-rep
            (map-set provider-reputation
              { provider: tx-sender }
              (merge current-rep {
                reliability-score: uptime-score
              })
            )
            false
          )
          (ok true)
        )
        ERR-INVALID-PARAMS
      )
      ERR-UNAUTHORIZED
    )
    ERR-API-NOT-FOUND
  )
)

;; Toggle API status
(define-public (toggle-api-status (api-id uint))
  (match (map-get? apis { api-id: api-id })
    api-info
    (if (is-eq tx-sender (get provider api-info))
      (begin
        (map-set apis
          { api-id: api-id }
          (merge api-info { is-active: (not (get is-active api-info)) })
        )
        (ok true)
      )
      ERR-UNAUTHORIZED
    )
    ERR-API-NOT-FOUND
  )
)

;; Read-only functions

(define-read-only (get-api (api-id uint))
  (map-get? apis { api-id: api-id })
)

(define-read-only (get-api-stats (api-id uint))
  (map-get? api-stats { api-id: api-id })
)

(define-read-only (get-provider-reputation (provider principal))
  (map-get? provider-reputation { provider: provider })
)

(define-read-only (get-api-rating (api-id uint) (rater principal))
  (map-get? api-ratings { api-id: api-id, rater: rater })
)

(define-read-only (get-user-usage (api-id uint) (user principal))
  (map-get? api-usage { api-id: api-id, user: user })
)

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

;; Admin functions (contract owner only)
(define-public (set-platform-fee-rate (new-rate uint))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (begin
      (var-set platform-fee-rate new-rate)
      (ok true)
    )
    ERR-UNAUTHORIZED
  )
)