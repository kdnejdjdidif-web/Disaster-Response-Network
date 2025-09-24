;; title: disaster-detection-monitoring
;; version: 1.0.0
;; summary: Satellite and drone data for early disaster detection and monitoring
;; description: This contract manages real-time disaster detection through satellite imagery analysis,
;;              drone network coordination, geographic risk assessment, and early warning systems.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-LOCATION (err u101))
(define-constant ERR-INVALID-SEVERITY (err u102))
(define-constant ERR-DISASTER-NOT-FOUND (err u103))
(define-constant ERR-INVALID-DATA-SOURCE (err u104))
(define-constant ERR-INSUFFICIENT-CONFIDENCE (err u105))
(define-constant ERR-DRONE-UNAVAILABLE (err u106))
(define-constant ERR-INVALID-COORDINATES (err u107))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-CONFIDENCE-THRESHOLD u70)
(define-constant MAX-DISASTER-SEVERITY u10)
(define-constant EMERGENCY-ALERT-THRESHOLD u8)
(define-constant MAX-COORDINATE-VALUE u9999999)

;; Disaster type constants
(define-constant DISASTER-EARTHQUAKE u1)
(define-constant DISASTER-FLOOD u2)
(define-constant DISASTER-WILDFIRE u3)
(define-constant DISASTER-HURRICANE u4)
(define-constant DISASTER-TSUNAMI u5)
(define-constant DISASTER-LANDSLIDE u6)
(define-constant DISASTER-VOLCANO u7)
(define-constant DISASTER-TORNADO u8)

;; Data source constants
(define-constant SOURCE-SATELLITE u1)
(define-constant SOURCE-DRONE u2)
(define-constant SOURCE-SEISMIC u3)
(define-constant SOURCE-WEATHER u4)
(define-constant SOURCE-GROUND-SENSOR u5)

;; Data variables
(define-data-var disaster-counter uint u0)
(define-data-var alert-counter uint u0)
(define-data-var active-drones uint u0)
(define-data-var system-active bool true)
(define-data-var maintenance-mode bool false)
(define-data-var last-system-update uint u0)

;; Data maps
;; Main disaster detection data structure
(define-map disasters
  { disaster-id: uint }
  {
    disaster-type: uint,
    latitude: uint,
    longitude: uint,
    severity-level: uint,
    confidence-score: uint,
    detection-time: uint,
    data-source: uint,
    reporter: principal,
    verified: bool,
    active: bool,
    affected-radius: uint,
    description: (string-ascii 256)
  }
)

;; Geographic risk assessment map
(define-map risk-zones
  { latitude: uint, longitude: uint }
  {
    risk-score: uint,
    primary-threats: (list 8 uint),
    last-assessment: uint,
    population-density: uint,
    infrastructure-density: uint,
    evacuation-routes: uint
  }
)

;; Active alerts tracking
(define-map active-alerts
  { alert-id: uint }
  {
    disaster-id: uint,
    alert-level: uint,
    issued-time: uint,
    estimated-impact-time: uint,
    affected-areas: (list 20 { lat: uint, lng: uint }),
    evacuation-recommended: bool,
    alert-message: (string-ascii 512),
    issuer: principal,
    acknowledgments: uint
  }
)

;; Drone coordination data
(define-map drone-missions
  { drone-id: (string-ascii 32) }
  {
    mission-type: uint,
    target-latitude: uint,
    target-longitude: uint,
    mission-status: uint,
    deployment-time: uint,
    estimated-return: uint,
    data-collected: bool,
    battery-level: uint,
    operator: principal
  }
)

;; Satellite data ingestion tracking
(define-map satellite-data
  { data-id: uint }
  {
    satellite-source: (string-ascii 64),
    capture-time: uint,
    latitude: uint,
    longitude: uint,
    data-type: uint,
    confidence-level: uint,
    anomaly-detected: bool,
    processing-status: uint,
    analysis-results: (string-ascii 256)
  }
)

;; Authorized data sources and operators
(define-map authorized-sources
  { source: principal }
  { authorized: bool, source-type: uint, reliability-score: uint }
)

;; System monitoring and performance metrics
(define-map system-metrics
  { metric-name: (string-ascii 32) }
  { value: uint, last-updated: uint, threshold: uint }
)

;; Public functions

;; Register a new disaster detection
(define-public (register-disaster 
  (disaster-type uint)
  (latitude uint)
  (longitude uint)
  (severity-level uint)
  (confidence-score uint)
  (data-source uint)
  (affected-radius uint)
  (description (string-ascii 256))
)
  (let (
    (disaster-id (+ (var-get disaster-counter) u1))
    (current-time stacks-block-height)
  )
    ;; Validation checks
    (asserts! (and (> disaster-type u0) (<= disaster-type u8)) ERR-INVALID-DATA-SOURCE)
    (asserts! (and (> latitude u0) (< latitude MAX-COORDINATE-VALUE)) ERR-INVALID-COORDINATES)
    (asserts! (and (> longitude u0) (< longitude MAX-COORDINATE-VALUE)) ERR-INVALID-COORDINATES)
    (asserts! (and (> severity-level u0) (<= severity-level MAX-DISASTER-SEVERITY)) ERR-INVALID-SEVERITY)
    (asserts! (>= confidence-score MIN-CONFIDENCE-THRESHOLD) ERR-INSUFFICIENT-CONFIDENCE)
    (asserts! (is-authorized-source tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Store disaster data
    (map-set disasters
      { disaster-id: disaster-id }
      {
        disaster-type: disaster-type,
        latitude: latitude,
        longitude: longitude,
        severity-level: severity-level,
        confidence-score: confidence-score,
        detection-time: current-time,
        data-source: data-source,
        reporter: tx-sender,
        verified: false,
        active: true,
        affected-radius: affected-radius,
        description: description
      }
    )
    
    ;; Update disaster counter
    (var-set disaster-counter disaster-id)
    
    ;; Generate alert if severity is high
    (if (>= severity-level EMERGENCY-ALERT-THRESHOLD)
      (begin 
        (unwrap! (generate-emergency-alert disaster-id) (err u999))
        (ok disaster-id)
      )
      (ok disaster-id)
    )
  )
)

;; Deploy drone for monitoring mission
(define-public (deploy-drone
  (drone-id (string-ascii 32))
  (target-latitude uint)
  (target-longitude uint)
  (mission-type uint)
  (estimated-duration uint)
)
  (let (
    (current-time stacks-block-height)
    (estimated-return (+ current-time estimated-duration))
  )
    ;; Validation
    (asserts! (is-authorized-source tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (> target-latitude u0) (< target-latitude MAX-COORDINATE-VALUE)) ERR-INVALID-COORDINATES)
    (asserts! (and (> target-longitude u0) (< target-longitude MAX-COORDINATE-VALUE)) ERR-INVALID-COORDINATES)
    
    ;; Check if drone is available
    (asserts! (is-none (map-get? drone-missions { drone-id: drone-id })) ERR-DRONE-UNAVAILABLE)
    
    ;; Deploy drone
    (map-set drone-missions
      { drone-id: drone-id }
      {
        mission-type: mission-type,
        target-latitude: target-latitude,
        target-longitude: target-longitude,
        mission-status: u1,
        deployment-time: current-time,
        estimated-return: estimated-return,
        data-collected: false,
        battery-level: u100,
        operator: tx-sender
      }
    )
    
    ;; Increment active drones counter
    (var-set active-drones (+ (var-get active-drones) u1))
    
    (ok true)
  )
)

;; Process satellite data
(define-public (process-satellite-data
  (satellite-source (string-ascii 64))
  (latitude uint)
  (longitude uint)
  (data-type uint)
  (confidence-level uint)
  (analysis-results (string-ascii 256))
)
  (let (
    (data-id (+ (var-get disaster-counter) u1))
    (current-time stacks-block-height)
    (anomaly-detected (>= confidence-level u80))
  )
    ;; Validation
    (asserts! (is-authorized-source tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (> latitude u0) (< latitude MAX-COORDINATE-VALUE)) ERR-INVALID-COORDINATES)
    (asserts! (and (> longitude u0) (< longitude MAX-COORDINATE-VALUE)) ERR-INVALID-COORDINATES)
    
    ;; Store satellite data
    (map-set satellite-data
      { data-id: data-id }
      {
        satellite-source: satellite-source,
        capture-time: current-time,
        latitude: latitude,
        longitude: longitude,
        data-type: data-type,
        confidence-level: confidence-level,
        anomaly-detected: anomaly-detected,
        processing-status: u1,
        analysis-results: analysis-results
      }
    )
    
    ;; If anomaly detected with high confidence, potentially trigger disaster registration
    (if anomaly-detected
      (begin
        (try! (update-risk-assessment latitude longitude confidence-level))
        (ok data-id)
      )
      (ok data-id)
    )
  )
)

;; Update geographic risk assessment
(define-public (update-risk-assessment
  (latitude uint)
  (longitude uint)
  (new-risk-score uint)
)
  (let (
    (current-time stacks-block-height)
    (existing-risk (map-get? risk-zones { latitude: latitude, longitude: longitude }))
  )
    ;; Validation
    (asserts! (is-authorized-source tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (> latitude u0) (< latitude MAX-COORDINATE-VALUE)) ERR-INVALID-COORDINATES)
    (asserts! (and (> longitude u0) (< longitude MAX-COORDINATE-VALUE)) ERR-INVALID-COORDINATES)
    (asserts! (<= new-risk-score u100) ERR-INVALID-SEVERITY)
    
    ;; Update or create risk zone
    (map-set risk-zones
      { latitude: latitude, longitude: longitude }
      (merge
        (default-to 
          {
            risk-score: u0,
            primary-threats: (list),
            last-assessment: u0,
            population-density: u0,
            infrastructure-density: u0,
            evacuation-routes: u0
          }
          existing-risk
        )
        {
          risk-score: new-risk-score,
          last-assessment: current-time
        }
      )
    )
    
    (ok true)
  )
)

;; Generate emergency alert
(define-public (generate-emergency-alert (disaster-id uint))
  (let (
    (alert-id (+ (var-get alert-counter) u1))
    (current-time stacks-block-height)
    (disaster-data (unwrap! (map-get? disasters { disaster-id: disaster-id }) ERR-DISASTER-NOT-FOUND))
  )
    ;; Create emergency alert
    (map-set active-alerts
      { alert-id: alert-id }
      {
        disaster-id: disaster-id,
        alert-level: (get severity-level disaster-data),
        issued-time: current-time,
        estimated-impact-time: (+ current-time u3600),
        affected-areas: (list { lat: (get latitude disaster-data), lng: (get longitude disaster-data) }),
        evacuation-recommended: (>= (get severity-level disaster-data) u9),
        alert-message: "Emergency disaster alert: Immediate action required",
        issuer: tx-sender,
        acknowledgments: u0
      }
    )
    
    ;; Update alert counter
    (var-set alert-counter alert-id)
    
    (ok alert-id)
  )
)

;; Read-only functions

;; Get disaster information
(define-read-only (get-disaster-info (disaster-id uint))
  (map-get? disasters { disaster-id: disaster-id })
)

;; Get risk assessment for location
(define-read-only (get-risk-assessment (latitude uint) (longitude uint))
  (map-get? risk-zones { latitude: latitude, longitude: longitude })
)

;; Get active alerts
(define-read-only (get-alert-info (alert-id uint))
  (map-get? active-alerts { alert-id: alert-id })
)

;; Get drone mission status
(define-read-only (get-drone-status (drone-id (string-ascii 32)))
  (map-get? drone-missions { drone-id: drone-id })
)

;; Get satellite data
(define-read-only (get-satellite-data (data-id uint))
  (map-get? satellite-data { data-id: data-id })
)

;; Get system statistics
(define-read-only (get-system-stats)
  {
    total-disasters: (var-get disaster-counter),
    active-alerts: (var-get alert-counter),
    active-drones: (var-get active-drones),
    system-active: (var-get system-active),
    maintenance-mode: (var-get maintenance-mode),
    last-update: (var-get last-system-update)
  }
)

;; Check if disasters are active in area
(define-read-only (check-area-status (latitude uint) (longitude uint) (radius uint))
  (let (
    (risk-data (map-get? risk-zones { latitude: latitude, longitude: longitude }))
  )
    (match risk-data
      some-risk (>= (get risk-score some-risk) u50)
      false
    )
  )
)

;; Private functions

;; Check if caller is authorized data source
(define-private (is-authorized-source (source principal))
  (match (map-get? authorized-sources { source: source })
    some-auth (get authorized some-auth)
    false
  )
)

;; Calculate distance between two coordinates (simplified)
(define-private (calculate-distance (lat1 uint) (lng1 uint) (lat2 uint) (lng2 uint))
  (let (
    (lat-diff (if (> lat1 lat2) (- lat1 lat2) (- lat2 lat1)))
    (lng-diff (if (> lng1 lng2) (- lng1 lng2) (- lng2 lng1)))
  )
    (+ lat-diff lng-diff) ;; Simplified Manhattan distance
  )
)

;; Initialize authorized sources (contract deployment)
(map-set authorized-sources { source: CONTRACT-OWNER } { authorized: true, source-type: u1, reliability-score: u100 })
