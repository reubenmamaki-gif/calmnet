;; CalmNet Core Contract
;; Decentralized mental health support platform with anonymous peer networks
;; Provides user registration, session management, token economy, and moderation

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-USER-NOT-FOUND (err u1001))
(define-constant ERR-USER-EXISTS (err u1002))
(define-constant ERR-SESSION-NOT-FOUND (err u1003))
(define-constant ERR-SESSION-FULL (err u1004))
(define-constant ERR-INVALID-RATING (err u1005))
(define-constant ERR-INSUFFICIENT-TOKENS (err u1006))
(define-constant ERR-REPORT-NOT-FOUND (err u1007))
(define-constant ERR-ALREADY-VOTED (err u1008))
(define-constant ERR-INVALID-MATCH-TYPE (err u1009))
(define-constant ERR-SESSION-ACTIVE (err u1010))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant INITIAL-TOKENS u100)
(define-constant SESSION-REWARD u10)
(define-constant MAX-SESSION-SIZE u8)
(define-constant MIN-RATING u1)
(define-constant MAX-RATING u5)
(define-constant MODERATION-THRESHOLD u3)

;; Match types for peer matching
(define-constant MATCH-TYPE-ANXIETY u1)
(define-constant MATCH-TYPE-DEPRESSION u2)
(define-constant MATCH-TYPE-STRESS u3)
(define-constant MATCH-TYPE-GRIEF u4)
(define-constant MATCH-TYPE-GENERAL u5)

;; Session status
(define-constant SESSION-STATUS-ACTIVE u1)
(define-constant SESSION-STATUS-COMPLETED u2)
(define-constant SESSION-STATUS-CANCELLED u3)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-reports uint u0)

;; User profile data map
(define-map users principal {
  user-id: uint,
  anonymous-handle: (string-ascii 32),
  tokens: uint,
  reputation-score: uint,
  total-sessions: uint,
  match-preferences: (list 5 uint),
  is-active: bool,
  joined-at: uint
})

;; Session data map
(define-map sessions uint {
  creator: principal,
  session-type: uint,
  max-participants: uint,
  current-participants: uint,
  participants: (list 8 principal),
  status: uint,
  created-at: uint,
  ended-at: (optional uint),
  topic-hash: (buff 32)
})

;; Session ratings
(define-map session-ratings {session-id: uint, user: principal} {
  rating: uint,
  feedback-hash: (optional (buff 32)),
  rated-at: uint
})

;; User tokens balance
(define-map user-tokens principal uint)

;; Moderation reports
(define-map reports uint {
  reporter: principal,
  reported-user: principal,
  session-id: (optional uint),
  report-type: uint,
  description-hash: (buff 32),
  votes-for: uint,
  votes-against: uint,
  status: uint,
  created-at: uint,
  resolved-at: (optional uint)
})

;; Moderation votes tracking
(define-map moderation-votes {report-id: uint, voter: principal} bool)

;; Peer matching queue
(define-map match-queue uint {
  user: principal,
  match-type: uint,
  preferences: (list 5 uint),
  created-at: uint
})

;; User session history
(define-map user-session-history {user: principal, session-id: uint} {
  joined-at: uint,
  contribution-score: uint,
  completed: bool
})

;; Private helper functions

;; Generate pseudo-random user ID based on block height and sender
(define-private (generate-user-id)
  (+ (var-get total-users) u1)
)

;; Generate session ID
(define-private (generate-session-id)
  (+ (var-get total-sessions) u1)
)

;; Generate report ID
(define-private (generate-report-id)
  (+ (var-get total-reports) u1)
)

;; Validate match type
(define-private (is-valid-match-type (match-type uint))
  (and (>= match-type u1) (<= match-type u5))
)

;; Validate rating
(define-private (is-valid-rating (rating uint))
  (and (>= rating MIN-RATING) (<= rating MAX-RATING))
)

;; Calculate reputation based on session participation and ratings
(define-private (calculate-reputation (user principal))
  (let (
    (user-data (unwrap! (map-get? users user) u0))
    (user-sessions (get total-sessions user-data))
    (base-score (get reputation-score user-data))
  )
    (+ base-score (* user-sessions u2))
  )
)

;; Check if user can afford token cost
(define-private (can-afford-tokens (user principal) (amount uint))
  (let (
    (balance (default-to u0 (map-get? user-tokens user)))
  )
    (>= balance amount)
  )
)

;; Public Functions

;; Register new user with anonymous profile
(define-public (register-user (anonymous-handle (string-ascii 32)) (match-preferences (list 5 uint)))
  (let (
    (user-id (generate-user-id))
    (current-block stacks-block-height)
  )
    (asserts! (is-none (map-get? users tx-sender)) ERR-USER-EXISTS)
    (asserts! (> (len anonymous-handle) u0) ERR-NOT-AUTHORIZED)
    
    ;; Validate match preferences
    (asserts! (<= (len match-preferences) u5) ERR-INVALID-MATCH-TYPE)
    
    ;; Create user profile
    (map-set users tx-sender {
      user-id: user-id,
      anonymous-handle: anonymous-handle,
      tokens: INITIAL-TOKENS,
      reputation-score: u10,
      total-sessions: u0,
      match-preferences: match-preferences,
      is-active: true,
      joined-at: current-block
    })
    
    ;; Set initial token balance
    (map-set user-tokens tx-sender INITIAL-TOKENS)
    
    ;; Update total users
    (var-set total-users user-id)
    
    (ok user-id)
  )
)

;; Update user match preferences
(define-public (update-match-preferences (new-preferences (list 5 uint)))
  (let (
    (user-data (unwrap! (map-get? users tx-sender) ERR-USER-NOT-FOUND))
  )
    (map-set users tx-sender 
      (merge user-data {match-preferences: new-preferences})
    )
    (ok true)
  )
)

;; Create new support session
(define-public (create-session (session-type uint) (max-participants uint) (topic-hash (buff 32)))
  (let (
    (session-id (generate-session-id))
    (current-block stacks-block-height)
    (user-data (unwrap! (map-get? users tx-sender) ERR-USER-NOT-FOUND))
  )
    (asserts! (is-valid-match-type session-type) ERR-INVALID-MATCH-TYPE)
    (asserts! (and (> max-participants u0) (<= max-participants MAX-SESSION-SIZE)) ERR-NOT-AUTHORIZED)
    
    ;; Create session
    (map-set sessions session-id {
      creator: tx-sender,
      session-type: session-type,
      max-participants: max-participants,
      current-participants: u1,
      participants: (list tx-sender),
      status: SESSION-STATUS-ACTIVE,
      created-at: current-block,
      ended-at: none,
      topic-hash: topic-hash
    })
    
    ;; Add to user's session history
    (map-set user-session-history {user: tx-sender, session-id: session-id} {
      joined-at: current-block,
      contribution-score: u0,
      completed: false
    })
    
    ;; Update total sessions
    (var-set total-sessions session-id)
    
    (ok session-id)
  )
)

;; Join existing session
(define-public (join-session (session-id uint))
  (let (
    (session-data (unwrap! (map-get? sessions session-id) ERR-SESSION-NOT-FOUND))
    (user-data (unwrap! (map-get? users tx-sender) ERR-USER-NOT-FOUND))
    (current-participants (get current-participants session-data))
    (max-participants (get max-participants session-data))
    (current-block stacks-block-height)
  )
    (asserts! (< current-participants max-participants) ERR-SESSION-FULL)
    (asserts! (is-eq (get status session-data) SESSION-STATUS-ACTIVE) ERR-SESSION-ACTIVE)
    
    ;; Update session participants
    (map-set sessions session-id 
      (merge session-data {
        current-participants: (+ current-participants u1),
        participants: (unwrap! (as-max-len? (append (get participants session-data) tx-sender) u8) ERR-SESSION-FULL)
      })
    )
    
    ;; Add to user's session history
    (map-set user-session-history {user: tx-sender, session-id: session-id} {
      joined-at: current-block,
      contribution-score: u0,
      completed: false
    })
    
    (ok true)
  )
)

;; End session and distribute rewards
(define-public (end-session (session-id uint))
  (let (
    (session-data (unwrap! (map-get? sessions session-id) ERR-SESSION-NOT-FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq (get creator session-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status session-data) SESSION-STATUS-ACTIVE) ERR-SESSION-ACTIVE)
    
    ;; Update session status
    (map-set sessions session-id 
      (merge session-data {
        status: SESSION-STATUS-COMPLETED,
        ended-at: (some current-block)
      })
    )
    
    ;; Reward participants
    (try! (reward-session-participants session-id (get participants session-data)))
    
    (ok true)
  )
)

;; Reward session participants with tokens
(define-private (reward-session-participants (session-id uint) (participants (list 8 principal)))
  (fold reward-participant participants (ok true))
)

(define-private (reward-participant (participant principal) (prev-result (response bool uint)))
  (match prev-result
    success 
      (let (
        (current-tokens (default-to u0 (map-get? user-tokens participant)))
        (user-data (default-to {user-id: u0, anonymous-handle: "", tokens: u0, reputation-score: u0, 
                               total-sessions: u0, match-preferences: (list), is-active: false, joined-at: u0} 
                               (map-get? users participant)))
      )
        ;; Add tokens
        (map-set user-tokens participant (+ current-tokens SESSION-REWARD))
        
        ;; Update user data
        (map-set users participant 
          (merge user-data {
            tokens: (+ (get tokens user-data) SESSION-REWARD),
            total-sessions: (+ (get total-sessions user-data) u1),
            reputation-score: (+ (get reputation-score user-data) u2)
          })
        )
        
        (ok true)
      )
    error (err error)
  )
)

;; Rate a completed session
(define-public (rate-session (session-id uint) (rating uint) (feedback-hash (optional (buff 32))))
  (let (
    (session-data (unwrap! (map-get? sessions session-id) ERR-SESSION-NOT-FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (is-valid-rating rating) ERR-INVALID-RATING)
    (asserts! (is-eq (get status session-data) SESSION-STATUS-COMPLETED) ERR-SESSION-ACTIVE)
    
    ;; Check if user was participant
    (asserts! (is-some (index-of (get participants session-data) tx-sender)) ERR-NOT-AUTHORIZED)
    
    ;; Store rating
    (map-set session-ratings {session-id: session-id, user: tx-sender} {
      rating: rating,
      feedback-hash: feedback-hash,
      rated-at: current-block
    })
    
    (ok true)
  )
)

;; Transfer tokens between users
(define-public (transfer-tokens (recipient principal) (amount uint))
  (let (
    (sender-balance (default-to u0 (map-get? user-tokens tx-sender)))
    (recipient-balance (default-to u0 (map-get? user-tokens recipient)))
  )
    (asserts! (is-some (map-get? users tx-sender)) ERR-USER-NOT-FOUND)
    (asserts! (is-some (map-get? users recipient)) ERR-USER-NOT-FOUND)
    (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-TOKENS)
    
    ;; Update balances
    (map-set user-tokens tx-sender (- sender-balance amount))
    (map-set user-tokens recipient (+ recipient-balance amount))
    
    (ok true)
  )
)

;; Report inappropriate behavior
(define-public (report-user (reported-user principal) (session-id (optional uint)) 
                           (report-type uint) (description-hash (buff 32)))
  (let (
    (report-id (generate-report-id))
    (current-block stacks-block-height)
  )
    (asserts! (is-some (map-get? users tx-sender)) ERR-USER-NOT-FOUND)
    (asserts! (is-some (map-get? users reported-user)) ERR-USER-NOT-FOUND)
    
    ;; Create report
    (map-set reports report-id {
      reporter: tx-sender,
      reported-user: reported-user,
      session-id: session-id,
      report-type: report-type,
      description-hash: description-hash,
      votes-for: u0,
      votes-against: u0,
      status: u1,
      created-at: current-block,
      resolved-at: none
    })
    
    ;; Update total reports
    (var-set total-reports report-id)
    
    (ok report-id)
  )
)

;; Vote on moderation report
(define-public (vote-on-report (report-id uint) (vote-for bool))
  (let (
    (report-data (unwrap! (map-get? reports report-id) ERR-REPORT-NOT-FOUND))
    (existing-vote (map-get? moderation-votes {report-id: report-id, voter: tx-sender}))
  )
    (asserts! (is-some (map-get? users tx-sender)) ERR-USER-NOT-FOUND)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    
    ;; Record vote
    (map-set moderation-votes {report-id: report-id, voter: tx-sender} vote-for)
    
    ;; Update vote counts
    (if vote-for
      (map-set reports report-id 
        (merge report-data {votes-for: (+ (get votes-for report-data) u1)})
      )
      (map-set reports report-id 
        (merge report-data {votes-against: (+ (get votes-against report-data) u1)})
      )
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get user profile
(define-read-only (get-user (user principal))
  (map-get? users user)
)

;; Get user token balance
(define-read-only (get-user-tokens (user principal))
  (default-to u0 (map-get? user-tokens user))
)

;; Get session details
(define-read-only (get-session (session-id uint))
  (map-get? sessions session-id)
)

;; Get session rating
(define-read-only (get-session-rating (session-id uint) (user principal))
  (map-get? session-ratings {session-id: session-id, user: user})
)

;; Get report details
(define-read-only (get-report (report-id uint))
  (map-get? reports report-id)
)

;; Get user's session history
(define-read-only (get-user-session (user principal) (session-id uint))
  (map-get? user-session-history {user: user, session-id: session-id})
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-users: (var-get total-users),
    total-sessions: (var-get total-sessions),
    total-reports: (var-get total-reports)
  }
)

;; Check if user is registered
(define-read-only (is-user-registered (user principal))
  (is-some (map-get? users user))
)

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
  (match (map-get? users user)
    user-data (some (calculate-reputation user))
    none
  )
)
