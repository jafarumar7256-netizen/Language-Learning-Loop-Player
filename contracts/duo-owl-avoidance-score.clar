;; duo-owl-avoidance-score
;; Smart contract for tracking and scoring language learners' ability to maintain consistent learning habits
;; Measures daily engagement and calculates avoidance scores based on missed reminders

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-streak (err u103))
(define-constant err-invalid-score (err u104))
(define-constant err-unauthorized (err u105))

;; Base points for calculating scores
(define-constant base-points u1000)
(define-constant streak-multiplier u10)
(define-constant penalty-per-miss u50)
(define-constant max-streak u365)

;; Data Variables
(define-data-var total-learners uint u0)
(define-data-var global-engagement-score uint u0)

;; Data Maps
;; Track learner profiles with engagement data
(define-map learner-profiles
  principal
  {
    username: (string-ascii 50),
    current-streak: uint,
    longest-streak: uint,
    total-reminders: uint,
    completed-reminders: uint,
    avoidance-score: uint,
    last-activity-block: uint,
    is-active: bool
  }
)

;; Track daily engagement records
(define-map daily-engagement
  { learner: principal, day: uint }
  {
    reminders-sent: uint,
    reminders-completed: uint,
    engagement-timestamp: uint
  }
)

;; Track achievement milestones
(define-map achievements
  { learner: principal, achievement-id: uint }
  {
    achievement-name: (string-ascii 100),
    achieved-at-block: uint,
    streak-at-achievement: uint
  }
)

;; Track global statistics by day
(define-map global-daily-stats
  uint
  {
    total-active-learners: uint,
    total-completions: uint,
    average-score: uint
  }
)

;; Read-only functions

;; Get learner profile information
(define-read-only (get-learner-profile (learner principal))
  (ok (map-get? learner-profiles learner))
)

;; Get daily engagement for a specific learner and day
(define-read-only (get-daily-engagement (learner principal) (day uint))
  (ok (map-get? daily-engagement { learner: learner, day: day }))
)

;; Get achievement by learner and achievement ID
(define-read-only (get-achievement (learner principal) (achievement-id uint))
  (ok (map-get? achievements { learner: learner, achievement-id: achievement-id }))
)

;; Get global statistics for a specific day
(define-read-only (get-global-daily-stats (day uint))
  (ok (map-get? global-daily-stats day))
)

;; Calculate current avoidance score based on completion rate
(define-read-only (calculate-avoidance-score (completed uint) (total uint))
  (let
    (
      (completion-rate (if (> total u0) (/ (* completed u100) total) u0))
      (score (if (>= completion-rate u80)
                 (+ base-points (* completion-rate u5))
                 (- base-points (* (- u100 completion-rate) u3))))
    )
    (ok score)
  )
)

;; Get total number of registered learners
(define-read-only (get-total-learners)
  (ok (var-get total-learners))
)

;; Get global engagement score
(define-read-only (get-global-engagement-score)
  (ok (var-get global-engagement-score))
)

;; Check if learner exists
(define-read-only (learner-exists (learner principal))
  (ok (is-some (map-get? learner-profiles learner)))
)

;; Public functions

;; Register a new learner
(define-public (register-learner (username (string-ascii 50)))
  (let
    (
      (learner tx-sender)
    )
    (asserts! (is-none (map-get? learner-profiles learner)) err-already-exists)
    (map-set learner-profiles learner
      {
        username: username,
        current-streak: u0,
        longest-streak: u0,
        total-reminders: u0,
        completed-reminders: u0,
        avoidance-score: base-points,
        last-activity-block: stacks-block-height,
        is-active: true
      }
    )
    (var-set total-learners (+ (var-get total-learners) u1))
    (ok true)
  )
)

;; Record daily reminder completion
(define-public (complete-reminder (day uint))
  (let
    (
      (learner tx-sender)
      (profile (unwrap! (map-get? learner-profiles learner) err-not-found))
      (daily-record (default-to 
        { reminders-sent: u0, reminders-completed: u0, engagement-timestamp: u0 }
        (map-get? daily-engagement { learner: learner, day: day })
      ))
      (new-completed (+ (get completed-reminders profile) u1))
      (new-total (+ (get total-reminders profile) u1))
      (new-streak (+ (get current-streak profile) u1))
    )
    ;; Update daily engagement
    (map-set daily-engagement { learner: learner, day: day }
      {
        reminders-sent: (+ (get reminders-sent daily-record) u1),
        reminders-completed: (+ (get reminders-completed daily-record) u1),
        engagement-timestamp: stacks-block-height
      }
    )
    ;; Update learner profile
    (map-set learner-profiles learner
      (merge profile {
        current-streak: new-streak,
        longest-streak: (if (> new-streak (get longest-streak profile)) new-streak (get longest-streak profile)),
        total-reminders: new-total,
        completed-reminders: new-completed,
        avoidance-score: (unwrap-panic (calculate-avoidance-score new-completed new-total)),
        last-activity-block: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Record a missed reminder
(define-public (miss-reminder (day uint))
  (let
    (
      (learner tx-sender)
      (profile (unwrap! (map-get? learner-profiles learner) err-not-found))
      (daily-record (default-to 
        { reminders-sent: u0, reminders-completed: u0, engagement-timestamp: u0 }
        (map-get? daily-engagement { learner: learner, day: day })
      ))
      (new-total (+ (get total-reminders profile) u1))
    )
    ;; Update daily engagement
    (map-set daily-engagement { learner: learner, day: day }
      {
        reminders-sent: (+ (get reminders-sent daily-record) u1),
        reminders-completed: (get reminders-completed daily-record),
        engagement-timestamp: stacks-block-height
      }
    )
    ;; Update learner profile with reset streak
    (map-set learner-profiles learner
      (merge profile {
        current-streak: u0,
        total-reminders: new-total,
        avoidance-score: (unwrap-panic (calculate-avoidance-score (get completed-reminders profile) new-total)),
        last-activity-block: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Award achievement to learner
(define-public (award-achievement (learner principal) (achievement-id uint) (achievement-name (string-ascii 100)))
  (let
    (
      (profile (unwrap! (map-get? learner-profiles learner) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set achievements { learner: learner, achievement-id: achievement-id }
      {
        achievement-name: achievement-name,
        achieved-at-block: stacks-block-height,
        streak-at-achievement: (get current-streak profile)
      }
    )
    (ok true)
  )
)

;; Update global daily statistics
(define-public (update-global-stats (day uint) (active-learners uint) (completions uint) (avg-score uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set global-daily-stats day
      {
        total-active-learners: active-learners,
        total-completions: completions,
        average-score: avg-score
      }
    )
    (var-set global-engagement-score avg-score)
    (ok true)
  )
)

;; Deactivate learner account
(define-public (deactivate-account)
  (let
    (
      (learner tx-sender)
      (profile (unwrap! (map-get? learner-profiles learner) err-not-found))
    )
    (map-set learner-profiles learner
      (merge profile { is-active: false })
    )
    (ok true)
  )
)

;; Reactivate learner account
(define-public (reactivate-account)
  (let
    (
      (learner tx-sender)
      (profile (unwrap! (map-get? learner-profiles learner) err-not-found))
    )
    (map-set learner-profiles learner
      (merge profile { is-active: true, last-activity-block: stacks-block-height })
    )
    (ok true)
  )
)

;; title: duo-owl-avoidance-score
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

