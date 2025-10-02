;; Reward System Contract
;; Module that gives rewards for healthy habits like walking or exercising

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-user-not-found (err u201))
(define-constant err-invalid-activity (err u202))
(define-constant err-insufficient-rewards (err u203))
(define-constant err-achievement-not-found (err u204))
(define-constant err-already-claimed (err u205))
(define-constant err-invalid-streak (err u206))

;; Activity type constants
(define-constant walking-activity u1)
(define-constant exercise-activity u2)
(define-constant meditation-activity u3)
(define-constant sleep-activity u4)
(define-constant nutrition-activity u5)

;; Reward multipliers and base values
(define-constant base-reward-points u10)
(define-constant streak-multiplier u2)
(define-constant weekly-bonus u50)
(define-constant achievement-bonus u100)
(define-constant max-daily-activities u10)
(define-constant streak-reset-threshold u48) ;; 2 days in blocks

;; Achievement thresholds
(define-constant first-steps-threshold u10)
(define-constant fitness-enthusiast-threshold u50)
(define-constant wellness-warrior-threshold u100)
(define-constant consistency-king-threshold u30) ;; 30 day streak

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-activities-logged uint u0)
(define-data-var total-rewards-distributed uint u0)

;; User activity tracking
(define-map user-profiles
  { user: principal }
  {
    total-points: uint,
    current-streak: uint,
    longest-streak: uint,
    last-activity: uint,
    activities-completed: uint,
    level: uint,
    weekly-activities: uint,
    week-start: uint
  }
)

;; Activity logs
(define-map activity-logs
  { user: principal, activity-id: uint }
  {
    activity-type: uint,
    timestamp: uint,
    points-earned: uint,
    streak-bonus: uint,
    description: (string-ascii 64)
  }
)

;; User achievement tracking
(define-map user-achievements
  { user: principal, achievement-id: uint }
  {
    achievement-name: (string-ascii 32),
    unlocked-at: uint,
    points-awarded: uint,
    description: (string-ascii 64)
  }
)

;; Daily activity summary
(define-map daily-summaries
  { user: principal, day: uint }
  {
    activities-count: uint,
    points-earned: uint,
    streak-maintained: bool
  }
)

;; Achievement definitions
(define-map achievements
  { achievement-id: uint }
  {
    name: (string-ascii 32),
    description: (string-ascii 64),
    threshold: uint,
    activity-type: uint,
    points-reward: uint
  }
)

;; Leaderboard tracking
(define-map leaderboard-entries
  { rank: uint }
  {
    user: principal,
    points: uint,
    streak: uint
  }
)

;; Private Functions

;; Calculate points for activity based on type and streak
(define-private (calculate-activity-points (activity-type uint) (current-streak uint))
  (let ((base-points (if (is-eq activity-type walking-activity)
                         base-reward-points
                         (if (is-eq activity-type exercise-activity)
                             (* base-reward-points u2)
                             (if (is-eq activity-type meditation-activity)
                                 (* base-reward-points u1)
                                 (if (is-eq activity-type sleep-activity)
                                     (* base-reward-points u1)
                                     base-reward-points
                                 )
                             )
                         )
                     ))
        (streak-bonus (if (> current-streak u5)
                          (* base-points (/ current-streak u5))
                          u0
                      )))
    (+ base-points streak-bonus)
  )
)

;; Update user streak based on activity timing
(define-private (update-user-streak (user-data (tuple 
                                                (total-points uint)
                                                (current-streak uint)
                                                (longest-streak uint)
                                                (last-activity uint)
                                                (activities-completed uint)
                                                (level uint)
                                                (weekly-activities uint)
                                                (week-start uint)
                                              )))
  (let ((time-since-last (- stacks-block-height (get last-activity user-data)))
        (current-streak (get current-streak user-data)))
    (if (> time-since-last streak-reset-threshold)
        ;; Reset streak if too much time passed
        (merge user-data { current-streak: u1 })
        ;; Continue or increment streak
        (let ((new-streak (+ current-streak u1)))
          (merge user-data {
            current-streak: new-streak,
            longest-streak: (if (> new-streak (get longest-streak user-data))
                               new-streak
                               (get longest-streak user-data)
                           )
          })
        )
    )
  )
)

;; Check and award achievements
(define-private (check-achievements (user principal) (activity-type uint) (total-activities uint) (current-streak uint))
  (let ((first-steps (>= total-activities first-steps-threshold))
        (fitness-enthusiast (and (is-eq activity-type exercise-activity) 
                                (>= total-activities fitness-enthusiast-threshold)))
        (wellness-warrior (>= total-activities wellness-warrior-threshold))
        (consistency-king (>= current-streak consistency-king-threshold)))
    
    ;; Award First Steps achievement
    (if (and first-steps (is-none (map-get? user-achievements { user: user, achievement-id: u1 })))
        (begin
          (map-set user-achievements
            { user: user, achievement-id: u1 }
            {
              achievement-name: "First Steps",
            unlocked-at: stacks-block-height,
              points-awarded: achievement-bonus,
              description: "Completed your first 10 activities"
            }
          )
          achievement-bonus
        )
        u0
    )
  )
)

;; Calculate user level based on total points
(define-private (calculate-user-level (total-points uint))
  (if (< total-points u100) u1
      (if (< total-points u500) u2
          (if (< total-points u1500) u3
              (if (< total-points u3500) u4
                  u5
              )
          )
      )
  )
)

;; Public Functions

;; Initialize user profile
(define-public (initialize-user)
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? user-profiles { user: caller })) err-owner-only)
    
    (map-set user-profiles
      { user: caller }
      {
        total-points: u0,
        current-streak: u0,
        longest-streak: u0,
        last-activity: u0,
        activities-completed: u0,
        level: u1,
        weekly-activities: u0,
        week-start: stacks-block-height
      }
    )
    
    (var-set total-users (+ (var-get total-users) u1))
    (ok caller)
  )
)

;; Log a healthy habit or activity
(define-public (log-activity (activity-type uint) (description (string-ascii 64)))
  (let ((caller tx-sender)
        (user-option (map-get? user-profiles { user: caller })))
    (asserts! (is-some user-option) err-user-not-found)
    (asserts! (and (>= activity-type u1) (<= activity-type u5)) err-invalid-activity)
    
    (let ((user-data (unwrap! user-option err-user-not-found))
          (activity-id (get activities-completed user-data)))
      
      ;; Update streak
      (let ((updated-user (update-user-streak user-data))
            (points-earned (calculate-activity-points activity-type (get current-streak updated-user)))
            (achievement-points (check-achievements caller activity-type 
                                                  (+ (get activities-completed updated-user) u1)
                                                  (get current-streak updated-user))))
        
        ;; Update user profile
        (let ((final-user (merge updated-user {
          total-points: (+ (get total-points updated-user) points-earned achievement-points),
          last-activity: stacks-block-height,
          activities-completed: (+ (get activities-completed updated-user) u1),
          level: (calculate-user-level (+ (get total-points updated-user) points-earned achievement-points)),
          weekly-activities: (+ (get weekly-activities updated-user) u1)
        })))
          
          (map-set user-profiles { user: caller } final-user)
          
          ;; Log the activity
          (map-set activity-logs
            { user: caller, activity-id: (+ activity-id u1) }
            {
              activity-type: activity-type,
              timestamp: stacks-block-height,
              points-earned: points-earned,
              streak-bonus: (if (> (get current-streak final-user) u5)
                               (/ points-earned u3)
                               u0
                           ),
              description: description
            }
          )
          
          ;; Update daily summary
          (let ((today (/ stacks-block-height u144))) ;; Approximate day
            (let ((daily-summary-option (map-get? daily-summaries { user: caller, day: today })))
              (match daily-summary-option
                existing-summary 
                  (map-set daily-summaries
                    { user: caller, day: today }
                    {
                      activities-count: (+ (get activities-count existing-summary) u1),
                      points-earned: (+ (get points-earned existing-summary) points-earned),
                      streak-maintained: true
                    }
                  )
                (map-set daily-summaries
                  { user: caller, day: today }
                  {
                    activities-count: u1,
                    points-earned: points-earned,
                    streak-maintained: true
                  }
                )
              )
            )
          )
          
          (var-set total-activities-logged (+ (var-get total-activities-logged) u1))
          (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) points-earned))
          
          (ok { points-earned: points-earned, new-streak: (get current-streak final-user) })
        )
      )
    )
  )
)

;; Claim weekly bonus for consistent activity
(define-public (claim-weekly-bonus)
  (let ((caller tx-sender)
        (user-option (map-get? user-profiles { user: caller })))
    (asserts! (is-some user-option) err-user-not-found)
    
    (let ((user-data (unwrap! user-option err-user-not-found))
          (weeks-passed (/ (- stacks-block-height (get week-start user-data)) u1008))) ;; 7 days * 144 blocks
      
      (asserts! (> weeks-passed u0) err-already-claimed)
      (asserts! (>= (get weekly-activities user-data) u5) err-insufficient-rewards) ;; Must have 5+ activities
      
      (let ((bonus-points (* weekly-bonus weeks-passed))
            (updated-user (merge user-data {
              total-points: (+ (get total-points user-data) bonus-points),
              weekly-activities: u0,
              week-start: stacks-block-height
            })))
        
        (map-set user-profiles { user: caller } updated-user)
        (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) bonus-points))
        
        (ok bonus-points)
      )
    )
  )
)

;; Read-only Functions

;; Get user profile and stats
(define-read-only (get-user-stats (user principal))
  (map-get? user-profiles { user: user })
)

;; Get activity log for user
(define-read-only (get-user-activity (user principal) (activity-id uint))
  (map-get? activity-logs { user: user, activity-id: activity-id })
)

;; Get user achievements
(define-read-only (get-user-achievement (user principal) (achievement-id uint))
  (map-get? user-achievements { user: user, achievement-id: achievement-id })
)

;; Get daily summary
(define-read-only (get-daily-summary (user principal) (day uint))
  (map-get? daily-summaries { user: user, day: day })
)

;; Get system statistics
(define-read-only (get-system-stats)
  (ok {
    total-users: (var-get total-users),
    total-activities: (var-get total-activities-logged),
    total-rewards: (var-get total-rewards-distributed)
  })
)

;; Check if user qualifies for weekly bonus
(define-read-only (can-claim-weekly-bonus (user principal))
  (match (map-get? user-profiles { user: user })
    user-data (let ((weeks-passed (/ (- stacks-block-height (get week-start user-data)) u1008)))
      (ok (and (> weeks-passed u0) (>= (get weekly-activities user-data) u5)))
    )
    err-user-not-found
  )
)

;; Get user's current level and progress to next level
(define-read-only (get-level-progress (user principal))
  (match (map-get? user-profiles { user: user })
    user-data (let ((current-points (get total-points user-data))
                    (current-level (get level user-data)))
      (ok {
        current-level: current-level,
        current-points: current-points,
        next-level-threshold: (if (is-eq current-level u1) u100
                                  (if (is-eq current-level u2) u500
                                      (if (is-eq current-level u3) u1500
                                          (if (is-eq current-level u4) u3500
                                              u5000
                                          )
                                      )
                                  )
                              ),
        points-to-next: (if (< current-level u5)
                           (- (if (is-eq current-level u1) u100
                                  (if (is-eq current-level u2) u500
                                      (if (is-eq current-level u3) u1500
                                          u3500
                                      )
                                  )
                              ) current-points)
                           u0
                       )
      })
    )
    err-user-not-found
  )
)
