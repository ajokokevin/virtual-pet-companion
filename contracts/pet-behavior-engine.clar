;; Pet Behavior Engine Contract
;; Module that simulates pet reactions based on user interactions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-pet-not-found (err u101))
(define-constant err-invalid-pet-id (err u102))
(define-constant err-pet-already-exists (err u103))
(define-constant err-insufficient-stats (err u104))
(define-constant err-invalid-action (err u105))

;; Pet status constants
(define-constant max-stat-value u100)
(define-constant min-stat-value u0)
(define-constant default-stat-value u50)
(define-constant critical-threshold u20)
(define-constant excellent-threshold u80)

;; Action constants
(define-constant feed-action u1)
(define-constant play-action u2)
(define-constant exercise-action u3)
(define-constant rest-action u4)

;; Data Variables
(define-data-var next-pet-id uint u1)
(define-data-var total-pets uint u0)

;; Pet data structure
(define-map pets
  { pet-id: uint }
  {
    owner: principal,
    name: (string-ascii 32),
    happiness: uint,
    hunger: uint,
    energy: uint,
    health: uint,
    last-interaction: uint,
    creation-time: uint,
    personality-traits: { playful: uint, lazy: uint, social: uint },
    evolution-stage: uint
  }
)

;; Owner to pet mapping
(define-map owner-pets
  { owner: principal }
  { pet-id: uint }
)

;; Pet interaction history
(define-map pet-interactions
  { pet-id: uint, interaction-id: uint }
  {
    action: uint,
    timestamp: uint,
    effect: { happiness-change: int, hunger-change: int, energy-change: int, health-change: int }
  }
)

;; Pet behavior patterns
(define-map behavior-patterns
  { pet-id: uint }
  {
    preferred-activities: (list 10 uint),
    activity-frequency: uint,
    mood-stability: uint,
    adaptation-rate: uint
  }
)

;; Private Functions

;; Calculate stat change based on current value and change amount
(define-private (apply-stat-change (current-value uint) (change int))
  (let ((new-value (+ (to-int current-value) change)))
    (if (< new-value 0)
        u0
        (if (> new-value (to-int max-stat-value))
            max-stat-value
            (to-uint new-value)
        )
    )
  )
)

;; Calculate personality influence on action effects
(define-private (apply-personality-modifier (base-change int) (trait-value uint) (action-type uint))
  (let ((modifier (if (is-eq action-type play-action)
                      (/ trait-value u10)
                      (if (is-eq action-type rest-action)
                          (/ (- max-stat-value trait-value) u10)
                          u5
                      )
                  )))
    (+ base-change (to-int modifier))
  )
)

;; Simulate time decay on pet stats
(define-private (apply-time-decay (pet-data (tuple 
                                            (owner principal)
                                            (name (string-ascii 32))
                                            (happiness uint)
                                            (hunger uint)
                                            (energy uint)
                                            (health uint)
                                            (last-interaction uint)
                                            (creation-time uint)
                                            (personality-traits (tuple (playful uint) (lazy uint) (social uint)))
                                            (evolution-stage uint)
                                          )))
  (let ((time-passed (- stacks-block-height (get last-interaction pet-data)))
        (decay-rate (if (> time-passed u144) u3 u1))) ;; More decay if neglected > 1 day
    (merge pet-data {
      happiness: (if (> (get happiness pet-data) decay-rate) 
                     (- (get happiness pet-data) decay-rate) 
                     u0),
      hunger: (apply-stat-change (get hunger pet-data) (to-int decay-rate)),
      energy: (if (> (get energy pet-data) (/ decay-rate u2)) 
                  (- (get energy pet-data) (/ decay-rate u2)) 
                  u0),
      health: (if (and (< (get happiness pet-data) critical-threshold) 
                       (< (get hunger pet-data) critical-threshold))
                  (if (> (get health pet-data) u1) (- (get health pet-data) u1) u0)
                  (get health pet-data)
              )
    })
  )
)

;; Generate interaction effects based on action and pet state
(define-private (calculate-interaction-effects (action uint) (pet-data (tuple 
                                                                        (owner principal)
                                                                        (name (string-ascii 32))
                                                                        (happiness uint)
                                                                        (hunger uint)
                                                                        (energy uint)
                                                                        (health uint)
                                                                        (last-interaction uint)
                                                                        (creation-time uint)
                                                                        (personality-traits (tuple (playful uint) (lazy uint) (social uint)))
                                                                        (evolution-stage uint)
                                                                      )))
  (let ((traits (get personality-traits pet-data)))
    (if (is-eq action feed-action)
        { happiness-change: 5, hunger-change: -15, energy-change: 0, health-change: 2 }
        (if (is-eq action play-action)
            { happiness-change: (apply-personality-modifier 10 (get playful traits) play-action), 
              hunger-change: 3, energy-change: -8, health-change: 1 }
            (if (is-eq action exercise-action)
                { happiness-change: 8, hunger-change: 5, energy-change: -12, health-change: 5 }
                (if (is-eq action rest-action)
                    { happiness-change: 2, hunger-change: 1, energy-change: 15, health-change: 1 }
                    { happiness-change: 0, hunger-change: 0, energy-change: 0, health-change: 0 }
                )
            )
        )
    )
  )
)

;; Public Functions

;; Create a new virtual pet
(define-public (create-pet (name (string-ascii 32)))
  (let ((pet-id (var-get next-pet-id))
        (caller tx-sender))
    (asserts! (is-none (map-get? owner-pets { owner: caller })) err-pet-already-exists)
    (asserts! (> (len name) u0) err-invalid-pet-id)
    
    (map-set pets
      { pet-id: pet-id }
      {
        owner: caller,
        name: name,
        happiness: default-stat-value,
        hunger: default-stat-value,
        energy: default-stat-value,
        health: default-stat-value,
        last-interaction: stacks-block-height,
        creation-time: stacks-block-height,
        personality-traits: { 
          playful: (+ u30 (mod stacks-block-height u40)),
          lazy: (+ u20 (mod (+ stacks-block-height u7) u50)),
          social: (+ u25 (mod (+ stacks-block-height u13) u45))
        },
        evolution-stage: u1
      }
    )
    
    (map-set owner-pets { owner: caller } { pet-id: pet-id })
    
    (map-set behavior-patterns
      { pet-id: pet-id }
      {
        preferred-activities: (list play-action feed-action rest-action),
        activity-frequency: u5,
        mood-stability: u60,
        adaptation-rate: u10
      }
    )
    
    (var-set next-pet-id (+ pet-id u1))
    (var-set total-pets (+ (var-get total-pets) u1))
    
    (ok pet-id)
  )
)

;; Interact with pet using specified action
(define-public (interact-with-pet (pet-id uint) (action uint))
  (let ((pet-option (map-get? pets { pet-id: pet-id }))
        (caller tx-sender))
    (asserts! (is-some pet-option) err-pet-not-found)
    (let ((pet-data (unwrap! pet-option err-pet-not-found)))
      (asserts! (is-eq (get owner pet-data) caller) err-owner-only)
      (asserts! (and (>= action u1) (<= action u4)) err-invalid-action)
      
      ;; Apply time decay first
      (let ((decayed-pet (apply-time-decay pet-data))
            (effects (calculate-interaction-effects action decayed-pet)))
        
        ;; Apply interaction effects
        (let ((updated-pet (merge decayed-pet {
          happiness: (apply-stat-change (get happiness decayed-pet) (get happiness-change effects)),
          hunger: (apply-stat-change (get hunger decayed-pet) (get hunger-change effects)),
          energy: (apply-stat-change (get energy decayed-pet) (get energy-change effects)),
          health: (apply-stat-change (get health decayed-pet) (get health-change effects)),
          last-interaction: stacks-block-height
        })))
          
          ;; Update pet data
          (map-set pets { pet-id: pet-id } updated-pet)
          
          ;; Log interaction
          (map-set pet-interactions
            { pet-id: pet-id, interaction-id: stacks-block-height }
            {
              action: action,
              timestamp: stacks-block-height,
              effect: effects
            }
          )
          
          (ok updated-pet)
        )
      )
    )
  )
)

;; Get pet status and information
(define-read-only (get-pet-status (pet-id uint))
  (let ((pet-option (map-get? pets { pet-id: pet-id })))
    (asserts! (is-some pet-option) err-pet-not-found)
    (let ((pet-data (unwrap! pet-option err-pet-not-found)))
      (ok (apply-time-decay pet-data))
    )
  )
)

;; Get pet by owner
(define-read-only (get-pet-by-owner (owner principal))
  (let ((owner-pet-option (map-get? owner-pets { owner: owner })))
    (match owner-pet-option
      pet-info (get-pet-status (get pet-id pet-info))
      err-pet-not-found
    )
  )
)

;; Get pet behavior patterns
(define-read-only (get-pet-behavior (pet-id uint))
  (map-get? behavior-patterns { pet-id: pet-id })
)

;; Get interaction history for a pet
(define-read-only (get-interaction-history (pet-id uint) (interaction-id uint))
  (map-get? pet-interactions { pet-id: pet-id, interaction-id: interaction-id })
)

;; Get total number of pets created
(define-read-only (get-total-pets)
  (ok (var-get total-pets))
)

;; Check if pet needs attention (any stat below critical threshold)
(define-read-only (needs-attention (pet-id uint))
  (match (get-pet-status pet-id)
    pet-data (ok (or 
        (< (get happiness pet-data) critical-threshold)
        (< (get hunger pet-data) critical-threshold)
        (< (get energy pet-data) critical-threshold)
        (< (get health pet-data) critical-threshold)
      ))
    error-val (err error-val)
  )
)
