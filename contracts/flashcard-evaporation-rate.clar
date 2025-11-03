;; flashcard-evaporation-rate
;; Smart contract for modeling vocabulary retention and calculating evaporation rates
;; Tracks how quickly learned words and phrases are forgotten, focusing on verb retention after 48 hours

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-word-type (err u203))
(define-constant err-invalid-rate (err u204))
(define-constant err-invalid-timestamp (err u205))

;; Word type constants
(define-constant word-type-verb u1)
(define-constant word-type-noun u2)
(define-constant word-type-adjective u3)
(define-constant word-type-phrase u4)

;; Evaporation rate thresholds (percentage retained after 48 hours)
(define-constant excellent-retention u90)
(define-constant good-retention u70)
(define-constant average-retention u50)
(define-constant poor-retention u30)

;; Time constants (in blocks, assuming ~10 min per block)
(define-constant blocks-per-hour u6)
(define-constant blocks-48-hours u288)
(define-constant blocks-7-days u1008)

;; Data Variables
(define-data-var total-flashcards uint u0)
(define-data-var total-learners uint u0)
(define-data-var global-retention-rate uint u0)

;; Data Maps

;; Track individual flashcards
(define-map flashcards
  { learner: principal, card-id: uint }
  {
    word: (string-utf8 100),
    word-type: uint,
    learned-at-block: uint,
    last-reviewed-block: uint,
    review-count: uint,
    successful-recalls: uint,
    failed-recalls: uint,
    retention-score: uint,
    is-active: bool
  }
)

;; Track learner vocabulary stats
(define-map learner-vocab-stats
  principal
  {
    total-cards: uint,
    active-cards: uint,
    total-reviews: uint,
    successful-reviews: uint,
    average-retention: uint,
    verbs-learned: uint,
    nouns-learned: uint,
    adjectives-learned: uint,
    phrases-learned: uint
  }
)

;; Track retention data after 48 hours
(define-map retention-48h
  { learner: principal, card-id: uint }
  {
    initial-score: uint,
    score-after-48h: uint,
    evaporation-rate: uint,
    measured-at-block: uint
  }
)

;; Track word type statistics
(define-map word-type-stats
  uint
  {
    total-words: uint,
    average-retention: uint,
    average-evaporation-rate: uint,
    most-difficult-count: uint
  }
)

;; Track review history
(define-map review-history
  { learner: principal, card-id: uint, review-number: uint }
  {
    reviewed-at-block: uint,
    recall-success: bool,
    time-since-last-review: uint,
    retention-at-review: uint
  }
)

;; Read-only functions

;; Get flashcard details
(define-read-only (get-flashcard (learner principal) (card-id uint))
  (ok (map-get? flashcards { learner: learner, card-id: card-id }))
)

;; Get learner vocabulary statistics
(define-read-only (get-learner-stats (learner principal))
  (ok (map-get? learner-vocab-stats learner))
)

;; Get 48-hour retention data
(define-read-only (get-retention-48h (learner principal) (card-id uint))
  (ok (map-get? retention-48h { learner: learner, card-id: card-id }))
)

;; Get word type statistics
(define-read-only (get-word-type-stats (word-type uint))
  (ok (map-get? word-type-stats word-type))
)

;; Get review history entry
(define-read-only (get-review-history (learner principal) (card-id uint) (review-number uint))
  (ok (map-get? review-history { learner: learner, card-id: card-id, review-number: review-number }))
)

;; Calculate evaporation rate
(define-read-only (calculate-evaporation-rate (initial-score uint) (current-score uint))
  (let
    (
      (score-drop (if (>= initial-score current-score) (- initial-score current-score) u0))
      (evaporation-rate (if (> initial-score u0) (/ (* score-drop u100) initial-score) u0))
    )
    (ok evaporation-rate)
  )
)

;; Calculate retention score based on success rate
(define-read-only (calculate-retention-score (successful uint) (total uint))
  (let
    (
      (success-rate (if (> total u0) (/ (* successful u100) total) u0))
    )
    (ok success-rate)
  )
)

;; Get total flashcards count
(define-read-only (get-total-flashcards)
  (ok (var-get total-flashcards))
)

;; Get global retention rate
(define-read-only (get-global-retention-rate)
  (ok (var-get global-retention-rate))
)

;; Check if card needs review (48 hours passed)
(define-read-only (needs-48h-review (learner principal) (card-id uint))
  (let
    (
      (card (map-get? flashcards { learner: learner, card-id: card-id }))
    )
    (match card
      flashcard-data
        (ok (>= (- stacks-block-height (get learned-at-block flashcard-data)) blocks-48-hours))
      (ok false)
    )
  )
)

;; Public functions

;; Create a new flashcard
(define-public (create-flashcard (card-id uint) (word (string-utf8 100)) (word-type uint))
  (let
    (
      (learner tx-sender)
      (stats (default-to
        { total-cards: u0, active-cards: u0, total-reviews: u0, successful-reviews: u0,
          average-retention: u0, verbs-learned: u0, nouns-learned: u0,
          adjectives-learned: u0, phrases-learned: u0 }
        (map-get? learner-vocab-stats learner)
      ))
    )
    (asserts! (is-none (map-get? flashcards { learner: learner, card-id: card-id })) err-already-exists)
    (asserts! (or (is-eq word-type word-type-verb)
                  (or (is-eq word-type word-type-noun)
                      (or (is-eq word-type word-type-adjective)
                          (is-eq word-type word-type-phrase))))
              err-invalid-word-type)
    
    ;; Create flashcard
    (map-set flashcards { learner: learner, card-id: card-id }
      {
        word: word,
        word-type: word-type,
        learned-at-block: stacks-block-height,
        last-reviewed-block: stacks-block-height,
        review-count: u0,
        successful-recalls: u0,
        failed-recalls: u0,
        retention-score: u100,
        is-active: true
      }
    )
    
    ;; Update learner stats
    (map-set learner-vocab-stats learner
      (merge stats {
        total-cards: (+ (get total-cards stats) u1),
        active-cards: (+ (get active-cards stats) u1),
        verbs-learned: (if (is-eq word-type word-type-verb) (+ (get verbs-learned stats) u1) (get verbs-learned stats)),
        nouns-learned: (if (is-eq word-type word-type-noun) (+ (get nouns-learned stats) u1) (get nouns-learned stats)),
        adjectives-learned: (if (is-eq word-type word-type-adjective) (+ (get adjectives-learned stats) u1) (get adjectives-learned stats)),
        phrases-learned: (if (is-eq word-type word-type-phrase) (+ (get phrases-learned stats) u1) (get phrases-learned stats))
      })
    )
    
    (var-set total-flashcards (+ (var-get total-flashcards) u1))
    (ok true)
  )
)

;; Record a successful review
(define-public (record-successful-review (card-id uint))
  (let
    (
      (learner tx-sender)
      (card (unwrap! (map-get? flashcards { learner: learner, card-id: card-id }) err-not-found))
      (stats (unwrap! (map-get? learner-vocab-stats learner) err-not-found))
      (new-successful (+ (get successful-recalls card) u1))
      (new-total-reviews (+ (get review-count card) u1))
      (new-retention (unwrap-panic (calculate-retention-score new-successful new-total-reviews)))
    )
    ;; Update flashcard
    (map-set flashcards { learner: learner, card-id: card-id }
      (merge card {
        last-reviewed-block: stacks-block-height,
        review-count: new-total-reviews,
        successful-recalls: new-successful,
        retention-score: new-retention
      })
    )
    
    ;; Record review history
    (map-set review-history { learner: learner, card-id: card-id, review-number: new-total-reviews }
      {
        reviewed-at-block: stacks-block-height,
        recall-success: true,
        time-since-last-review: (- stacks-block-height (get last-reviewed-block card)),
        retention-at-review: new-retention
      }
    )
    
    ;; Update learner stats
    (map-set learner-vocab-stats learner
      (merge stats {
        total-reviews: (+ (get total-reviews stats) u1),
        successful-reviews: (+ (get successful-reviews stats) u1)
      })
    )
    
    (ok true)
  )
)

;; Record a failed review
(define-public (record-failed-review (card-id uint))
  (let
    (
      (learner tx-sender)
      (card (unwrap! (map-get? flashcards { learner: learner, card-id: card-id }) err-not-found))
      (stats (unwrap! (map-get? learner-vocab-stats learner) err-not-found))
      (new-failed (+ (get failed-recalls card) u1))
      (new-total-reviews (+ (get review-count card) u1))
      (new-retention (unwrap-panic (calculate-retention-score (get successful-recalls card) new-total-reviews)))
    )
    ;; Update flashcard
    (map-set flashcards { learner: learner, card-id: card-id }
      (merge card {
        last-reviewed-block: stacks-block-height,
        review-count: new-total-reviews,
        failed-recalls: new-failed,
        retention-score: new-retention
      })
    )
    
    ;; Record review history
    (map-set review-history { learner: learner, card-id: card-id, review-number: new-total-reviews }
      {
        reviewed-at-block: stacks-block-height,
        recall-success: false,
        time-since-last-review: (- stacks-block-height (get last-reviewed-block card)),
        retention-at-review: new-retention
      }
    )
    
    ;; Update learner stats
    (map-set learner-vocab-stats learner
      (merge stats {
        total-reviews: (+ (get total-reviews stats) u1)
      })
    )
    
    (ok true)
  )
)

;; Record 48-hour retention measurement
(define-public (measure-48h-retention (card-id uint) (score-after uint))
  (let
    (
      (learner tx-sender)
      (card (unwrap! (map-get? flashcards { learner: learner, card-id: card-id }) err-not-found))
      (time-elapsed (- stacks-block-height (get learned-at-block card)))
    )
    (asserts! (>= time-elapsed blocks-48-hours) err-invalid-timestamp)
    
    (let
      (
        (initial-score (get retention-score card))
        (evap-rate (unwrap-panic (calculate-evaporation-rate u100 score-after)))
      )
      (map-set retention-48h { learner: learner, card-id: card-id }
        {
          initial-score: u100,
          score-after-48h: score-after,
          evaporation-rate: evap-rate,
          measured-at-block: stacks-block-height
        }
      )
      (ok true)
    )
  )
)

;; Update word type statistics
(define-public (update-word-type-stats (word-type uint) (total uint) (avg-retention uint) (avg-evap uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set word-type-stats word-type
      {
        total-words: total,
        average-retention: avg-retention,
        average-evaporation-rate: avg-evap,
        most-difficult-count: u0
      }
    )
    (ok true)
  )
)

;; Deactivate a flashcard
(define-public (deactivate-flashcard (card-id uint))
  (let
    (
      (learner tx-sender)
      (card (unwrap! (map-get? flashcards { learner: learner, card-id: card-id }) err-not-found))
      (stats (unwrap! (map-get? learner-vocab-stats learner) err-not-found))
    )
    (map-set flashcards { learner: learner, card-id: card-id }
      (merge card { is-active: false })
    )
    (map-set learner-vocab-stats learner
      (merge stats {
        active-cards: (if (> (get active-cards stats) u0) (- (get active-cards stats) u1) u0)
      })
    )
    (ok true)
  )
)

;; Update global retention rate
(define-public (update-global-retention (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set global-retention-rate new-rate)
    (ok true)
  )
)

;; title: flashcard-evaporation-rate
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

