;; title: resource-allocation-optimization
;; version: 1.0.0
;; summary: AI-driven optimal allocation of emergency resources and personnel
;; description: This contract implements intelligent resource allocation algorithms for emergency supplies,
;;              personnel deployment, supply chain management, and priority-based distribution during disasters.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INSUFFICIENT-RESOURCES (err u201))
(define-constant ERR-INVALID-PRIORITY (err u202))
(define-constant ERR-REQUEST-NOT-FOUND (err u203))
(define-constant ERR-INVALID-LOCATION (err u204))
(define-constant ERR-RESOURCE-NOT-FOUND (err u205))
(define-constant ERR-PERSONNEL-NOT-AVAILABLE (err u206))
(define-constant ERR-INVALID-ALLOCATION (err u207))
(define-constant ERR-DEPLOYMENT-FAILED (err u208))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-PRIORITY-LEVEL u10)
(define-constant CRITICAL-PRIORITY-THRESHOLD u8)
(define-constant MAX-ALLOCATION-AMOUNT u1000000)
(define-constant MIN-RESPONSE-TIME u3600) ;; 1 hour in seconds
(define-constant MAX-DEPLOYMENT-RADIUS u1000000) ;; Maximum deployment distance

;; Resource type constants
(define-constant RESOURCE-MEDICAL-SUPPLIES u1)
(define-constant RESOURCE-FOOD u2)
(define-constant RESOURCE-WATER u3)
(define-constant RESOURCE-SHELTER u4)
(define-constant RESOURCE-EQUIPMENT u5)
(define-constant RESOURCE-FUEL u6)
(define-constant RESOURCE-COMMUNICATION u7)
(define-constant RESOURCE-TRANSPORTATION u8)

;; Personnel type constants
(define-constant PERSONNEL-MEDICAL u1)
(define-constant PERSONNEL-RESCUE u2)
(define-constant PERSONNEL-FIREFIGHTER u3)
(define-constant PERSONNEL-ENGINEER u4)
(define-constant PERSONNEL-COORDINATOR u5)
(define-constant PERSONNEL-LOGISTICS u6)
(define-constant PERSONNEL-COMMUNICATION u7)

;; Allocation status constants
(define-constant STATUS-PENDING u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-DEPLOYED u3)
(define-constant STATUS-DELIVERED u4)
(define-constant STATUS-CANCELLED u5)

;; Data variables
(define-data-var allocation-counter uint u0)
(define-data-var request-counter uint u0)
(define-data-var deployment-counter uint u0)
(define-data-var total-resources-allocated uint u0)
(define-data-var active-deployments uint u0)
(define-data-var optimization-enabled bool true)
(define-data-var emergency-mode bool false)

;; Resource inventory tracking
(define-map resource-inventory
  { resource-type: uint, location-id: uint }
  {
    available-quantity: uint,
    reserved-quantity: uint,
    allocated-quantity: uint,
    last-updated: uint,
    supplier: principal,
    expiry-date: (optional uint),
    storage-conditions: (string-ascii 128),
    quality-status: uint
  }
)

;; Resource allocation requests
(define-map allocation-requests
  { request-id: uint }
  {
    requester: principal,
    disaster-id: uint,
    resource-type: uint,
    requested-quantity: uint,
    priority-level: uint,
    target-location-lat: uint,
    target-location-lng: uint,
    urgency-deadline: uint,
    request-time: uint,
    status: uint,
    justification: (string-ascii 512),
    population-affected: uint,
    estimated-impact: uint
  }
)

;; Approved resource allocations
(define-map resource-allocations
  { allocation-id: uint }
  {
    request-id: uint,
    resource-type: uint,
    allocated-quantity: uint,
    source-location-lat: uint,
    source-location-lng: uint,
    target-location-lat: uint,
    target-location-lng: uint,
    allocation-time: uint,
    estimated-delivery: uint,
    transport-method: uint,
    allocation-status: uint,
    allocator: principal,
    optimization-score: uint,
    cost-estimate: uint
  }
)

;; Personnel deployment tracking
(define-map personnel-deployments
  { deployment-id: uint }
  {
    personnel-type: uint,
    personnel-count: uint,
    deployment-location-lat: uint,
    deployment-location-lng: uint,
    deployment-time: uint,
    estimated-duration: uint,
    mission-type: uint,
    team-leader: principal,
    skill-requirements: (list 10 uint),
    deployment-status: uint,
    equipment-assigned: (list 20 uint),
    performance-metrics: uint
  }
)

;; Supply chain tracking
(define-map supply-chain
  { chain-id: uint }
  {
    resource-type: uint,
    origin-location-lat: uint,
    origin-location-lng: uint,
    destination-location-lat: uint,
    destination-location-lng: uint,
    transport-mode: uint,
    departure-time: uint,
    estimated-arrival: uint,
    current-status: uint,
    tracking-updates: (list 50 { timestamp: uint, location-lat: uint, location-lng: uint, status: uint }),
    cargo-manifest: (string-ascii 1024)
  }
)

;; AI optimization parameters and weights
(define-map optimization-parameters
  { parameter-name: (string-ascii 32) }
  {
    weight: uint,
    threshold: uint,
    optimization-factor: uint,
    last-calibrated: uint
  }
)

;; Performance metrics and analytics
(define-map allocation-metrics
  { metric-type: (string-ascii 32) }
  {
    total-count: uint,
    success-rate: uint,
    average-response-time: uint,
    efficiency-score: uint,
    cost-effectiveness: uint,
    last-calculated: uint
  }
)

;; Authorized allocation managers
(define-map authorized-allocators
  { allocator: principal }
  {
    authorized: bool,
    authorization-level: uint,
    specializations: (list 10 uint),
    allocation-history: uint,
    success-rate: uint
  }
)

;; Public functions

;; Submit resource allocation request
(define-public (submit-resource-request
  (disaster-id uint)
  (resource-type uint)
  (requested-quantity uint)
  (priority-level uint)
  (target-lat uint)
  (target-lng uint)
  (urgency-deadline uint)
  (justification (string-ascii 512))
  (population-affected uint)
)
  (let (
    (request-id (+ (var-get request-counter) u1))
    (current-time stacks-block-height)
  )
    ;; Validation checks
    (asserts! (and (> resource-type u0) (<= resource-type u8)) ERR-INVALID-ALLOCATION)
    (asserts! (and (> priority-level u0) (<= priority-level MAX-PRIORITY-LEVEL)) ERR-INVALID-PRIORITY)
    (asserts! (and (> target-lat u0) (< target-lat u9999999)) ERR-INVALID-LOCATION)
    (asserts! (and (> target-lng u0) (< target-lng u9999999)) ERR-INVALID-LOCATION)
    (asserts! (<= requested-quantity MAX-ALLOCATION-AMOUNT) ERR-INVALID-ALLOCATION)
    (asserts! (> urgency-deadline current-time) ERR-INVALID-ALLOCATION)
    
    ;; Store allocation request
    (map-set allocation-requests
      { request-id: request-id }
      {
        requester: tx-sender,
        disaster-id: disaster-id,
        resource-type: resource-type,
        requested-quantity: requested-quantity,
        priority-level: priority-level,
        target-location-lat: target-lat,
        target-location-lng: target-lng,
        urgency-deadline: urgency-deadline,
        request-time: current-time,
        status: STATUS-PENDING,
        justification: justification,
        population-affected: population-affected,
        estimated-impact: (calculate-impact-score priority-level population-affected)
      }
    )
    
    ;; Update request counter
    (var-set request-counter request-id)
    
    ;; Auto-approve high-priority critical requests
    (if (>= priority-level CRITICAL-PRIORITY-THRESHOLD)
      (begin 
        (try! (process-allocation-request request-id true))
        (ok request-id)
      )
      (ok request-id)
    )
  )
)

;; Process allocation request (approve/deny)
(define-public (process-allocation-request (request-id uint) (approved bool))
  (let (
    (request-data (unwrap! (map-get? allocation-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
    (allocation-id (+ (var-get allocation-counter) u1))
  )
    ;; Authorization check
    (asserts! (is-authorized-allocator tx-sender) ERR-NOT-AUTHORIZED)
    
    (if approved
      (begin
        ;; Find optimal resource source using AI algorithm
        (let (
          (optimal-source (unwrap! (find-optimal-source 
            (get resource-type request-data)
            (get target-location-lat request-data)
            (get target-location-lng request-data)
            (get requested-quantity request-data)
          ) ERR-INSUFFICIENT-RESOURCES))
        )
          ;; Create allocation
          (map-set resource-allocations
            { allocation-id: allocation-id }
            {
              request-id: request-id,
              resource-type: (get resource-type request-data),
              allocated-quantity: (get requested-quantity request-data),
              source-location-lat: (get source-lat optimal-source),
              source-location-lng: (get source-lng optimal-source),
              target-location-lat: (get target-location-lat request-data),
              target-location-lng: (get target-location-lng request-data),
              allocation-time: stacks-block-height,
              estimated-delivery: (+ stacks-block-height (get delivery-time optimal-source)),
              transport-method: (get transport-method optimal-source),
              allocation-status: STATUS-APPROVED,
              allocator: tx-sender,
              optimization-score: (get optimization-score optimal-source),
              cost-estimate: (get cost-estimate optimal-source)
            }
          )
          
          ;; Update inventory
          (try! (update-resource-inventory 
            (get resource-type request-data)
            (get location-id optimal-source)
            (get requested-quantity request-data)
          ))
          
          ;; Update request status
          (map-set allocation-requests
            { request-id: request-id }
            (merge request-data { status: STATUS-APPROVED })
          )
          
          ;; Update counters
          (var-set allocation-counter allocation-id)
          (var-set total-resources-allocated 
            (+ (var-get total-resources-allocated) (get requested-quantity request-data))
          )
          
          (ok allocation-id)
        )
      )
      ;; Request denied
      (begin
        (map-set allocation-requests
          { request-id: request-id }
          (merge request-data { status: STATUS-CANCELLED })
        )
        (ok u0)
      )
    )
  )
)

;; Deploy personnel to disaster zone
(define-public (deploy-personnel
  (personnel-type uint)
  (personnel-count uint)
  (deployment-lat uint)
  (deployment-lng uint)
  (estimated-duration uint)
  (mission-type uint)
  (skill-requirements (list 10 uint))
)
  (let (
    (deployment-id (+ (var-get deployment-counter) u1))
    (current-time stacks-block-height)
  )
    ;; Validation
    (asserts! (is-authorized-allocator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (> personnel-type u0) (<= personnel-type u7)) ERR-INVALID-ALLOCATION)
    (asserts! (and (> deployment-lat u0) (< deployment-lat u9999999)) ERR-INVALID-LOCATION)
    (asserts! (and (> deployment-lng u0) (< deployment-lng u9999999)) ERR-INVALID-LOCATION)
    (asserts! (and (> personnel-count u0) (<= personnel-count u1000)) ERR-INVALID-ALLOCATION)
    
    ;; Check personnel availability
    (asserts! (check-personnel-availability personnel-type personnel-count) ERR-PERSONNEL-NOT-AVAILABLE)
    
    ;; Create deployment
    (map-set personnel-deployments
      { deployment-id: deployment-id }
      {
        personnel-type: personnel-type,
        personnel-count: personnel-count,
        deployment-location-lat: deployment-lat,
        deployment-location-lng: deployment-lng,
        deployment-time: current-time,
        estimated-duration: estimated-duration,
        mission-type: mission-type,
        team-leader: tx-sender,
        skill-requirements: skill-requirements,
        deployment-status: STATUS-DEPLOYED,
        equipment-assigned: (list),
        performance-metrics: u0
      }
    )
    
    ;; Update counters
    (var-set deployment-counter deployment-id)
    (var-set active-deployments (+ (var-get active-deployments) u1))
    
    (ok deployment-id)
  )
)

;; Update resource inventory
(define-public (update-inventory
  (resource-type uint)
  (location-id uint)
  (quantity-change int)
  (operation-type uint)
)
  (let (
    (current-inventory (map-get? resource-inventory { resource-type: resource-type, location-id: location-id }))
    (current-time stacks-block-height)
  )
    ;; Authorization check
    (asserts! (is-authorized-allocator tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Update inventory based on operation type
    (match current-inventory
      some-inventory
        (let (
          (new-available (if (> quantity-change 0)
            (+ (get available-quantity some-inventory) (to-uint quantity-change))
            (if (>= (get available-quantity some-inventory) (to-uint (- 0 quantity-change)))
              (- (get available-quantity some-inventory) (to-uint (- 0 quantity-change)))
              u0
            )
          ))
        )
          (map-set resource-inventory
            { resource-type: resource-type, location-id: location-id }
            (merge some-inventory {
              available-quantity: new-available,
              last-updated: current-time
            })
          )
          (ok true)
        )
      ;; Create new inventory entry if none exists
      (begin
        (asserts! (> quantity-change 0) ERR-INSUFFICIENT-RESOURCES)
        (map-set resource-inventory
          { resource-type: resource-type, location-id: location-id }
          {
            available-quantity: (to-uint quantity-change),
            reserved-quantity: u0,
            allocated-quantity: u0,
            last-updated: current-time,
            supplier: tx-sender,
            expiry-date: none,
            storage-conditions: "Standard",
            quality-status: u10
          }
        )
        (ok true)
      )
    )
  )
)

;; Read-only functions

;; Get allocation request details
(define-read-only (get-allocation-request (request-id uint))
  (map-get? allocation-requests { request-id: request-id })
)

;; Get resource allocation details
(define-read-only (get-resource-allocation (allocation-id uint))
  (map-get? resource-allocations { allocation-id: allocation-id })
)

;; Get personnel deployment details
(define-read-only (get-personnel-deployment (deployment-id uint))
  (map-get? personnel-deployments { deployment-id: deployment-id })
)

;; Get resource inventory status
(define-read-only (get-inventory-status (resource-type uint) (location-id uint))
  (map-get? resource-inventory { resource-type: resource-type, location-id: location-id })
)

;; Get system statistics
(define-read-only (get-allocation-stats)
  {
    total-requests: (var-get request-counter),
    total-allocations: (var-get allocation-counter),
    total-deployments: (var-get deployment-counter),
    resources-allocated: (var-get total-resources-allocated),
    active-deployments: (var-get active-deployments),
    optimization-enabled: (var-get optimization-enabled),
    emergency-mode: (var-get emergency-mode)
  }
)

;; Calculate optimal allocation score
(define-read-only (calculate-allocation-score
  (priority-level uint)
  (distance uint)
  (resource-availability uint)
  (cost uint)
)
  (let (
    (priority-weight u40)
    (distance-weight u30)
    (availability-weight u20)
    (cost-weight u10)
    (max-score u1000)
  )
    ;; Weighted scoring algorithm
    (let (
      (priority-score (* priority-level priority-weight))
      (distance-score (* (if (< distance u100) (- u100 distance) u1) distance-weight))
      (availability-score (* (if (<= resource-availability u10) resource-availability u10) availability-weight))
      (cost-score (* (if (< cost u1000) (- u1000 (/ cost u10)) u1) cost-weight))
    )
      (if (<= (+ priority-score distance-score availability-score cost-score) max-score) (+ priority-score distance-score availability-score cost-score) max-score)
    )
  )
)

;; Check resource availability in area
(define-read-only (check-resource-availability (resource-type uint) (location-lat uint) (location-lng uint) (radius uint))
  ;; Simplified availability check - would integrate with inventory system
  (let (
    (base-availability u100)
  )
    (if (>= base-availability u10)
      { available: true, quantity: base-availability, sources: u3 }
      { available: false, quantity: u0, sources: u0 }
    )
  )
)

;; Private functions

;; Check if caller is authorized allocator
(define-private (is-authorized-allocator (allocator principal))
  (match (map-get? authorized-allocators { allocator: allocator })
    some-auth (get authorized some-auth)
    false
  )
)

;; Find optimal resource source using AI algorithm
(define-private (find-optimal-source (resource-type uint) (target-lat uint) (target-lng uint) (quantity uint))
  ;; Simplified optimization algorithm - would integrate with real AI/ML models
  (let (
    (base-score u75)
    (estimated-delivery u7200) ;; 2 hours
  )
    (ok {
      source-lat: u1000000,
      source-lng: u1000000,
      location-id: u1,
      delivery-time: estimated-delivery,
      transport-method: u1,
      optimization-score: base-score,
      cost-estimate: u5000
    })
  )
)

;; Update resource inventory after allocation
(define-private (update-resource-inventory (resource-type uint) (location-id uint) (allocated-quantity uint))
  (let (
    (current-inventory (map-get? resource-inventory { resource-type: resource-type, location-id: location-id }))
  )
    (match current-inventory
      some-inventory
        (if (>= (get available-quantity some-inventory) allocated-quantity)
          (begin
            (map-set resource-inventory
              { resource-type: resource-type, location-id: location-id }
              (merge some-inventory {
                available-quantity: (- (get available-quantity some-inventory) allocated-quantity),
                allocated-quantity: (+ (get allocated-quantity some-inventory) allocated-quantity)
              })
            )
            (ok true)
          )
          ERR-INSUFFICIENT-RESOURCES
        )
      ERR-RESOURCE-NOT-FOUND
    )
  )
)

;; Calculate impact score based on priority and population
(define-private (calculate-impact-score (priority uint) (population uint))
  (let (
    (priority-factor (* priority u10))
    (population-factor (/ population u1000))
  )
    (+ priority-factor population-factor)
  )
)

;; Check personnel availability
(define-private (check-personnel-availability (personnel-type uint) (count uint))
  ;; Simplified availability check - would integrate with personnel management system
  (>= u50 count) ;; Assume 50 personnel available of each type
)

;; Initialize authorized allocators (contract deployment)
(map-set authorized-allocators 
  { allocator: CONTRACT-OWNER } 
  { authorized: true, authorization-level: u10, specializations: (list), allocation-history: u0, success-rate: u100 }
)
