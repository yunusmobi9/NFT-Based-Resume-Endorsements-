(define-non-fungible-token endorsement-nft uint)

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_UNAUTHORIZED (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_ENDORSER (err u104))
(define-constant ERR_SELF_ENDORSEMENT (err u105))
(define-constant ERR_NOT_VERIFIER (err u106))
(define-constant ERR_BADGE_EXISTS (err u107))
(define-constant ERR_ENDORSEMENT_NOT_OWNED (err u108))

(define-constant BASE_SCORE u100)
(define-constant ENDORSEMENT_POINTS u10)
(define-constant VERIFICATION_BONUS u50)
(define-constant SKILL_POINTS u5)
(define-constant ACTIVITY_DECAY_BLOCKS u4320)

(define-data-var endorsement-id-nonce uint u1)
(define-data-var profile-id-nonce uint u1)
(define-data-var badge-id-nonce uint u1)

(define-map profiles
  { profile-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    title: (string-ascii 100),
    bio: (string-ascii 500),
    created-at: uint,
    active: bool
  }
)

(define-map profile-by-owner
  { owner: principal }
  { profile-id: uint }
)

(define-map skills
  { profile-id: uint, skill: (string-ascii 30) }
  {
    endorsement-count: uint,
    added-at: uint
  }
)

(define-map endorsements
  { endorsement-id: uint }
  {
    profile-id: uint,
    skill: (string-ascii 30),
    endorser: principal,
    message: (string-ascii 200),
    created-at: uint,
    nft-id: uint
  }
)

(define-map endorsement-exists
  { profile-id: uint, skill: (string-ascii 30), endorser: principal }
  { endorsement-id: uint, active: bool }
)

(define-map user-endorsements
  { endorser: principal }
  { endorsement-ids: (list 100 uint) }
)

(define-map profile-endorsements
  { profile-id: uint }
  { endorsement-ids: (list 200 uint) }
)

(define-map trusted-verifiers
  { verifier: principal }
  {
    name: (string-ascii 50),
    verified-at: uint,
    active: bool
  }
)

(define-map verification-badges
  { badge-id: uint }
  {
    profile-id: uint,
    verifier: principal,
    badge-type: (string-ascii 30),
    metadata: (string-ascii 200),
    issued-at: uint
  }
)

(define-map token-uris
  { token-id: uint }
  { uri: (string-ascii 200) }
)

(define-map profile-badges
  { profile-id: uint }
  { badge-ids: (list 50 uint) }
)

(define-map verifier-badges
  { verifier: principal }
  { badge-ids: (list 100 uint) }
)

(define-map reputation-scores
  { profile-id: uint }
  {
    score: uint,
    last-updated: uint,
    endorsement-count: uint,
    skill-count: uint
  }
)

(define-map profile-handles
  { handle: (string-ascii 40) }
  { profile-id: uint }
)

(define-map handle-by-profile
  { profile-id: uint }
  { handle: (string-ascii 40) }
)

(define-read-only (get-last-token-id)
  (ok (- (var-get endorsement-id-nonce) u1))
)

(define-read-only (get-token-uri (token-id uint))
  (match (map-get? token-uris { token-id: token-id })
    data (ok (some (get uri data)))
    (ok none)
  )
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? endorsement-nft token-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR_UNAUTHORIZED)
    (nft-transfer? endorsement-nft token-id sender recipient)
  )
)

(define-public (set-token-uri (token-id uint) (uri (string-ascii 200)))
  (let
    (
      (owner (unwrap! (nft-get-owner? endorsement-nft token-id) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender owner) ERR_UNAUTHORIZED)
    (map-set token-uris { token-id: token-id } { uri: uri })
    (ok true)
  )
)

(define-public (create-profile (name (string-ascii 50)) (title (string-ascii 100)) (bio (string-ascii 500)))
  (let
    (
      (profile-id (var-get profile-id-nonce))
      (existing-profile (map-get? profile-by-owner { owner: tx-sender }))
    )
    (asserts! (is-none existing-profile) ERR_ALREADY_EXISTS)
    (map-set profiles
      { profile-id: profile-id }
      {
        owner: tx-sender,
        name: name,
        title: title,
        bio: bio,
        created-at: stacks-block-height,
        active: true
      }
    )
    (map-set profile-by-owner { owner: tx-sender } { profile-id: profile-id })
    (try! (update-reputation-score profile-id))
    (var-set profile-id-nonce (+ profile-id u1))
    (ok profile-id)
  )
)

(define-public (update-profile (name (string-ascii 50)) (title (string-ascii 100)) (bio (string-ascii 500)))
  (let
    (
      (profile-lookup (map-get? profile-by-owner { owner: tx-sender }))
      (profile-id (get profile-id (unwrap! profile-lookup ERR_NOT_FOUND)))
      (profile-data (unwrap! (map-get? profiles { profile-id: profile-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq (get owner profile-data) tx-sender) ERR_UNAUTHORIZED)
    (map-set profiles
      { profile-id: profile-id }
      (merge profile-data {
        name: name,
        title: title,
        bio: bio
      })
    )
    (ok profile-id)
  )
)

(define-public (add-skill (skill (string-ascii 30)))
  (let
    (
      (profile-lookup (map-get? profile-by-owner { owner: tx-sender }))
      (profile-id (get profile-id (unwrap! profile-lookup ERR_NOT_FOUND)))
      (skill-key { profile-id: profile-id, skill: skill })
    )
    (asserts! (is-none (map-get? skills skill-key)) ERR_ALREADY_EXISTS)
    (map-set skills skill-key {
      endorsement-count: u0,
      added-at: stacks-block-height
    })
    (try! (update-reputation-score profile-id))
    (ok true)
  )
)

(define-public (endorse-skill (profile-id uint) (skill (string-ascii 30)) (message (string-ascii 200)))
  (let
    (
      (endorsement-id (var-get endorsement-id-nonce))
      (profile-data (unwrap! (map-get? profiles { profile-id: profile-id }) ERR_NOT_FOUND))
      (skill-key { profile-id: profile-id, skill: skill })
      (skill-data (unwrap! (map-get? skills skill-key) ERR_NOT_FOUND))
      (endorsement-key { profile-id: profile-id, skill: skill, endorser: tx-sender })
    )
    (asserts! (not (is-eq tx-sender (get owner profile-data))) ERR_SELF_ENDORSEMENT)
    (asserts! (is-none (map-get? endorsement-exists endorsement-key)) ERR_ALREADY_EXISTS)
    
    (try! (nft-mint? endorsement-nft endorsement-id tx-sender))
    
    (map-set endorsements
      { endorsement-id: endorsement-id }
      {
        profile-id: profile-id,
        skill: skill,
        endorser: tx-sender,
        message: message,
        created-at: stacks-block-height,
        nft-id: endorsement-id
      }
    )
    
    (map-set endorsement-exists endorsement-key { endorsement-id: endorsement-id, active: true })
    
    (map-set skills skill-key
      (merge skill-data { endorsement-count: (+ (get endorsement-count skill-data) u1) })
    )
    
    (let
      (
        (current-user-endorsements (default-to (list) (get endorsement-ids (map-get? user-endorsements { endorser: tx-sender }))))
        (current-profile-endorsements (default-to (list) (get endorsement-ids (map-get? profile-endorsements { profile-id: profile-id }))))
      )
      (map-set user-endorsements
        { endorser: tx-sender }
        { endorsement-ids: (unwrap! (as-max-len? (append current-user-endorsements endorsement-id) u100) ERR_NOT_FOUND) }
      )
      (map-set profile-endorsements
        { profile-id: profile-id }
        { endorsement-ids: (unwrap! (as-max-len? (append current-profile-endorsements endorsement-id) u200) ERR_NOT_FOUND) }
      )
    )
    
    (try! (update-reputation-score profile-id))
    (var-set endorsement-id-nonce (+ endorsement-id u1))
    (ok endorsement-id)
  )
)

(define-read-only (get-profile (profile-id uint))
  (map-get? profiles { profile-id: profile-id })
)

(define-read-only (get-profile-by-owner (owner principal))
  (match (map-get? profile-by-owner { owner: owner })
    profile-lookup (map-get? profiles { profile-id: (get profile-id profile-lookup) })
    none
  )
)

(define-read-only (get-skill (profile-id uint) (skill (string-ascii 30)))
  (map-get? skills { profile-id: profile-id, skill: skill })
)

(define-read-only (get-endorsement (endorsement-id uint))
  (map-get? endorsements { endorsement-id: endorsement-id })
)

(define-read-only (get-endorsement-by-endorser (profile-id uint) (skill (string-ascii 30)) (endorser principal))
  (match (map-get? endorsement-exists { profile-id: profile-id, skill: skill, endorser: endorser })
    endorsement-lookup (map-get? endorsements { endorsement-id: (get endorsement-id endorsement-lookup) })
    none
  )
)

(define-read-only (get-user-endorsements (endorser principal))
  (map-get? user-endorsements { endorser: endorser })
)

(define-read-only (get-profile-endorsements (profile-id uint))
  (map-get? profile-endorsements { profile-id: profile-id })
)

(define-read-only (get-next-profile-id)
  (var-get profile-id-nonce)
)

(define-read-only (get-next-endorsement-id)
  (var-get endorsement-id-nonce)
)

(define-public (authorize-verifier (verifier principal) (name (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (map-set trusted-verifiers
      { verifier: verifier }
      {
        name: name,
        verified-at: stacks-block-height,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (revoke-verifier (verifier principal))
  (let
    (
      (verifier-data (unwrap! (map-get? trusted-verifiers { verifier: verifier }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (map-set trusted-verifiers
      { verifier: verifier }
      (merge verifier-data { active: false })
    )
    (ok true)
  )
)

(define-public (issue-verification-badge (profile-id uint) (badge-type (string-ascii 30)) (metadata (string-ascii 200)))
  (let
    (
      (badge-id (var-get badge-id-nonce))
      (verifier-data (unwrap! (map-get? trusted-verifiers { verifier: tx-sender }) ERR_NOT_VERIFIER))
      (profile-data (unwrap! (map-get? profiles { profile-id: profile-id }) ERR_NOT_FOUND))
    )
    (asserts! (get active verifier-data) ERR_NOT_VERIFIER)
    
    (map-set verification-badges
      { badge-id: badge-id }
      {
        profile-id: profile-id,
        verifier: tx-sender,
        badge-type: badge-type,
        metadata: metadata,
        issued-at: stacks-block-height
      }
    )
    
    (let
      (
        (current-profile-badges (default-to (list) (get badge-ids (map-get? profile-badges { profile-id: profile-id }))))
        (current-verifier-badges (default-to (list) (get badge-ids (map-get? verifier-badges { verifier: tx-sender }))))
      )
      (map-set profile-badges
        { profile-id: profile-id }
        { badge-ids: (unwrap! (as-max-len? (append current-profile-badges badge-id) u50) ERR_NOT_FOUND) }
      )
      (map-set verifier-badges
        { verifier: tx-sender }
        { badge-ids: (unwrap! (as-max-len? (append current-verifier-badges badge-id) u100) ERR_NOT_FOUND) }
      )
    )
    
    (var-set badge-id-nonce (+ badge-id u1))
    (ok badge-id)
  )
)

(define-read-only (get-trusted-verifier (verifier principal))
  (map-get? trusted-verifiers { verifier: verifier })
)

(define-read-only (get-verification-badge (badge-id uint))
  (map-get? verification-badges { badge-id: badge-id })
)

(define-read-only (get-profile-badges (profile-id uint))
  (map-get? profile-badges { profile-id: profile-id })
)

(define-read-only (get-verifier-badges (verifier principal))
  (map-get? verifier-badges { verifier: verifier })
)

(define-read-only (is-profile-verified (profile-id uint))
  (match (map-get? profile-badges { profile-id: profile-id })
    badge-data (> (len (get badge-ids badge-data)) u0)
    false
  )
)

(define-read-only (get-next-badge-id)
  (var-get badge-id-nonce)
)

(define-private (calculate-activity-bonus (profile-id uint))
  (let
    (
      (profile-data (unwrap! (map-get? profiles { profile-id: profile-id }) u0))
      (blocks-since-creation (- stacks-block-height (get created-at profile-data)))
    )
    (if (< blocks-since-creation ACTIVITY_DECAY_BLOCKS)
      u20
      u0
    )
  )
)

(define-private (count-profile-skills (profile-id uint))
  (let
    (
      (endorsement-data (map-get? profile-endorsements { profile-id: profile-id }))
    )
    (match endorsement-data
      data (len (get endorsement-ids data))
      u0
    )
  )
)

(define-public (update-reputation-score (profile-id uint))
  (let
    (
      (profile-data (unwrap! (map-get? profiles { profile-id: profile-id }) ERR_NOT_FOUND))
      (current-score (default-to { score: BASE_SCORE, last-updated: u0, endorsement-count: u0, skill-count: u0 } 
                       (map-get? reputation-scores { profile-id: profile-id })))
      (endorsement-data (map-get? profile-endorsements { profile-id: profile-id }))
      (badge-data (map-get? profile-badges { profile-id: profile-id }))
      (endorsement-count (match endorsement-data 
                           data (len (get endorsement-ids data)) 
                           u0))
      (badge-count (match badge-data 
                     data (len (get badge-ids data)) 
                     u0))
      (activity-bonus (calculate-activity-bonus profile-id))
      (calculated-score (+ BASE_SCORE
                          (* endorsement-count ENDORSEMENT_POINTS)
                          (* badge-count VERIFICATION_BONUS)
                          activity-bonus))
    )
    (map-set reputation-scores
      { profile-id: profile-id }
      {
        score: calculated-score,
        last-updated: stacks-block-height,
        endorsement-count: endorsement-count,
        skill-count: (count-profile-skills profile-id)
      }
    )
    (ok calculated-score)
  )
)

(define-read-only (get-reputation-score (profile-id uint))
  (let
    (
      (score-data (map-get? reputation-scores { profile-id: profile-id }))
      (profile-data (map-get? profiles { profile-id: profile-id }))
    )
    (match score-data
      reputation (some reputation)
      (match profile-data
        profile (some {
          score: BASE_SCORE,
          last-updated: u0,
          endorsement-count: u0,
          skill-count: u0
        })
        none
      )
    )
  )
)

(define-read-only (get-profile-rank (target-score uint))
  (ok u1)
)

(define-public (refresh-reputation (profile-id uint))
  (update-reputation-score profile-id)
)

(define-public (withdraw-endorsement (endorsement-id uint))
  (let
    (
      (endorsement-data (unwrap! (map-get? endorsements { endorsement-id: endorsement-id }) ERR_NOT_FOUND))
      (profile-id (get profile-id endorsement-data))
      (skill (get skill endorsement-data))
      (endorser (get endorser endorsement-data))
      (skill-key { profile-id: profile-id, skill: skill })
      (skill-data (unwrap! (map-get? skills skill-key) ERR_NOT_FOUND))
      (endorsement-key { profile-id: profile-id, skill: skill, endorser: endorser })
      (endorsement-status (unwrap! (map-get? endorsement-exists endorsement-key) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender endorser) ERR_ENDORSEMENT_NOT_OWNED)
    (asserts! (get active endorsement-status) ERR_NOT_FOUND)
    
    (map-set endorsement-exists endorsement-key 
      { endorsement-id: (get endorsement-id endorsement-status), active: false })
    
    (map-set skills skill-key
      (merge skill-data { 
        endorsement-count: (if (> (get endorsement-count skill-data) u0) 
                             (- (get endorsement-count skill-data) u1) 
                             u0) 
      })
    )
    
    (try! (update-reputation-score profile-id))
    (ok true)
  )
)

(define-read-only (is-endorsement-active (profile-id uint) (skill (string-ascii 30)) (endorser principal))
  (match (map-get? endorsement-exists { profile-id: profile-id, skill: skill, endorser: endorser })
    status (get active status)
    false
  )
)

(define-read-only (get-active-endorsement-count (profile-id uint) (skill (string-ascii 30)))
  (match (map-get? skills { profile-id: profile-id, skill: skill })
    skill-data (get endorsement-count skill-data)
    u0
  )
)

(define-public (set-profile-handle (handle (string-ascii 40)))
  (let
    (
      (profile-lookup (map-get? profile-by-owner { owner: tx-sender }))
      (profile-id (get profile-id (unwrap! profile-lookup ERR_NOT_FOUND)))
      (existing-handle (map-get? handle-by-profile { profile-id: profile-id }))
      (handle-lookup (map-get? profile-handles { handle: handle }))
    )
    (asserts! (is-none existing-handle) ERR_ALREADY_EXISTS)
    (asserts! (is-none handle-lookup) ERR_ALREADY_EXISTS)
    (map-set handle-by-profile { profile-id: profile-id } { handle: handle })
    (map-set profile-handles { handle: handle } { profile-id: profile-id })
    (ok true)
  )
)

(define-read-only (get-profile-by-handle (handle (string-ascii 40)))
  (match (map-get? profile-handles { handle: handle })
    data (map-get? profiles { profile-id: (get profile-id data) })
    none
  )
)

(define-read-only (get-handle-by-profile (profile-id uint))
  (map-get? handle-by-profile { profile-id: profile-id })
)
