;; NGO Logistics Network - Blockchain-Tracked Donation Movement System
;; This contract manages the transparent tracking of donated goods and equipment
;; through the entire humanitarian supply chain from donors to beneficiaries.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-delivered (err u105))
(define-constant err-organization-inactive (err u106))
(define-constant err-invalid-checkpoint (err u107))
(define-constant err-no-issue-flagged (err u108))
(define-constant err-invalid-quantity (err u109))
(define-constant err-invalid-value (err u110))

;; Donation status constants
(define-constant status-registered u1)
(define-constant status-in-transit u2)
(define-constant status-at-checkpoint u3)
(define-constant status-delivered u4)
(define-constant status-issue-flagged u5)

;; Organization type constants
(define-constant org-type-ngo u1)
(define-constant org-type-logistics u2)
(define-constant org-type-warehouse u3)
(define-constant org-type-customs u4)
(define-constant org-type-distributor u5)

;; Data Variables
(define-data-var donation-nonce uint u0)
(define-data-var checkpoint-nonce uint u0)
(define-data-var organization-nonce uint u0)
(define-data-var network-initialized bool false)
(define-data-var total-donations-value uint u0)
(define-data-var total-delivered-count uint u0)

;; Data Maps

;; Organizations registry - verified participants in the logistics network
(define-map organizations
  { org-id: uint }
  {
    name: (string-ascii 100),
    org-type: uint,
    wallet: principal,
    is-active: bool,
    registration-time: uint,
    total-handled: uint,
    verification-level: uint
  }
)

;; Organization lookup by principal
(define-map organization-by-principal
  { wallet: principal }
  { org-id: uint }
)

;; Donation records - main tracking data for each donated item
(define-map donations
  { donation-id: uint }
  {
    item-description: (string-ascii 200),
    item-category: (string-ascii 50),
    quantity: uint,
    unit-value: uint,
    total-value: uint,
    donor: principal,
    donor-name: (string-ascii 100),
    beneficiary-name: (string-ascii 100),
    beneficiary-location: (string-ascii 100),
    current-location: (string-ascii 100),
    current-status: uint,
    current-handler: uint,
    created-at: uint,
    delivered-at: uint,
    checkpoint-count: uint,
    issue-description: (string-ascii 200),
    has-active-issue: bool
  }
)

;; Checkpoints - movement records through the supply chain
(define-map checkpoints
  { checkpoint-id: uint }
  {
    donation-id: uint,
    location-name: (string-ascii 100),
    location-coordinates: (string-ascii 50),
    handler-org-id: uint,
    handler-principal: principal,
    timestamp: uint,
    notes: (string-ascii 200),
    temperature: int,
    checkpoint-type: (string-ascii 30)
  }
)

;; Donation checkpoint mapping for history tracking
(define-map donation-checkpoints
  { donation-id: uint, index: uint }
  { checkpoint-id: uint }
)

;; Authorized checkpoint validators
(define-map checkpoint-validators
  { validator: principal }
  { authorized: bool }
)

;; Statistics tracking
(define-map organization-statistics
  { org-id: uint }
  {
    total-processed: uint,
    total-delivered: uint,
    average-handling-time: uint,
    issues-reported: uint
  }
)

;; Private Functions

(define-private (is-valid-status (status uint))
  (or
    (is-eq status status-registered)
    (or
      (is-eq status status-in-transit)
      (or
        (is-eq status status-at-checkpoint)
        (or
          (is-eq status status-delivered)
          (is-eq status status-issue-flagged)
        )
      )
    )
  )
)

(define-private (is-valid-org-type (org-type uint))
  (or
    (is-eq org-type org-type-ngo)
    (or
      (is-eq org-type org-type-logistics)
      (or
        (is-eq org-type org-type-warehouse)
        (or
          (is-eq org-type org-type-customs)
          (is-eq org-type org-type-distributor)
        )
      )
    )
  )
)

(define-private (increment-org-handled-count (org-id uint))
  (match (map-get? organizations { org-id: org-id })
    org-data
      (map-set organizations
        { org-id: org-id }
        (merge org-data { total-handled: (+ (get total-handled org-data) u1) })
      )
    false
  )
)

;; Read-only Functions

(define-read-only (get-donation-details (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

(define-read-only (get-organization-info (org-id uint))
  (map-get? organizations { org-id: org-id })
)

(define-read-only (get-checkpoint-info (checkpoint-id uint))
  (map-get? checkpoints { checkpoint-id: checkpoint-id })
)

(define-read-only (get-donation-checkpoint (donation-id uint) (index uint))
  (match (map-get? donation-checkpoints { donation-id: donation-id, index: index })
    checkpoint-ref
      (map-get? checkpoints { checkpoint-id: (get checkpoint-id checkpoint-ref) })
    none
  )
)

(define-read-only (get-organization-by-wallet (wallet principal))
  (match (map-get? organization-by-principal { wallet: wallet })
    org-ref
      (map-get? organizations { org-id: (get org-id org-ref) })
    none
  )
)

(define-read-only (get-organization-stats (org-id uint))
  (map-get? organization-statistics { org-id: org-id })
)

(define-read-only (is-checkpoint-validator (validator principal))
  (default-to false
    (get authorized (map-get? checkpoint-validators { validator: validator }))
  )
)

(define-read-only (get-network-stats)
  {
    total-donations: (var-get donation-nonce),
    total-checkpoints: (var-get checkpoint-nonce),
    total-organizations: (var-get organization-nonce),
    total-value: (var-get total-donations-value),
    total-delivered: (var-get total-delivered-count),
    network-initialized: (var-get network-initialized)
  }
)

(define-read-only (verify-delivery-status (donation-id uint))
  (match (map-get? donations { donation-id: donation-id })
    donation
      (ok {
        is-delivered: (is-eq (get current-status donation) status-delivered),
        delivered-at: (get delivered-at donation),
        current-location: (get current-location donation),
        beneficiary: (get beneficiary-name donation)
      })
    err-not-found
  )
)

(define-read-only (count-donation-checkpoints (donation-id uint))
  (match (map-get? donations { donation-id: donation-id })
    donation
      (ok (get checkpoint-count donation))
    err-not-found
  )
)

;; Public Functions

(define-public (initialize-network)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get network-initialized)) err-already-exists)
    (var-set network-initialized true)
    (ok true)
  )
)

(define-public (register-organization
  (name (string-ascii 100))
  (org-type uint)
  (wallet principal)
  (verification-level uint)
)
  (let
    (
      (new-org-id (+ (var-get organization-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-org-type org-type) err-invalid-status)
    (asserts! (is-none (map-get? organization-by-principal { wallet: wallet })) err-already-exists)
    
    (map-set organizations
      { org-id: new-org-id }
      {
        name: name,
        org-type: org-type,
        wallet: wallet,
        is-active: true,
        registration-time: stacks-block-height,
        total-handled: u0,
        verification-level: verification-level
      }
    )
    
    (map-set organization-by-principal
      { wallet: wallet }
      { org-id: new-org-id }
    )
    
    (map-set organization-statistics
      { org-id: new-org-id }
      {
        total-processed: u0,
        total-delivered: u0,
        average-handling-time: u0,
        issues-reported: u0
      }
    )
    
    (var-set organization-nonce new-org-id)
    (ok new-org-id)
  )
)

(define-public (update-organization-status (org-id uint) (is-active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? organizations { org-id: org-id })
      org-data
        (begin
          (map-set organizations
            { org-id: org-id }
            (merge org-data { is-active: is-active })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

(define-public (set-checkpoint-validator (validator principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set checkpoint-validators
      { validator: validator }
      { authorized: authorized }
    )
    (ok true)
  )
)

(define-public (create-donation
  (item-description (string-ascii 200))
  (item-category (string-ascii 50))
  (quantity uint)
  (unit-value uint)
  (donor-name (string-ascii 100))
  (beneficiary-name (string-ascii 100))
  (beneficiary-location (string-ascii 100))
  (initial-location (string-ascii 100))
)
  (let
    (
      (new-donation-id (+ (var-get donation-nonce) u1))
      (total-value (* quantity unit-value))
    )
    (asserts! (var-get network-initialized) err-unauthorized)
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (> unit-value u0) err-invalid-value)
    
    (map-set donations
      { donation-id: new-donation-id }
      {
        item-description: item-description,
        item-category: item-category,
        quantity: quantity,
        unit-value: unit-value,
        total-value: total-value,
        donor: tx-sender,
        donor-name: donor-name,
        beneficiary-name: beneficiary-name,
        beneficiary-location: beneficiary-location,
        current-location: initial-location,
        current-status: status-registered,
        current-handler: u0,
        created-at: stacks-block-height,
        delivered-at: u0,
        checkpoint-count: u0,
        issue-description: "",
        has-active-issue: false
      }
    )
    
    (var-set donation-nonce new-donation-id)
    (var-set total-donations-value (+ (var-get total-donations-value) total-value))
    (ok new-donation-id)
  )
)

(define-public (record-checkpoint
  (donation-id uint)
  (location-name (string-ascii 100))
  (location-coordinates (string-ascii 50))
  (notes (string-ascii 200))
  (temperature int)
  (checkpoint-type (string-ascii 30))
)
  (let
    (
      (new-checkpoint-id (+ (var-get checkpoint-nonce) u1))
      (org-lookup (map-get? organization-by-principal { wallet: tx-sender }))
    )
    (asserts! (is-some org-lookup) err-unauthorized)
    
    (match (map-get? donations { donation-id: donation-id })
      donation
        (let
          (
            (handler-org-id (get org-id (unwrap-panic org-lookup)))
            (new-checkpoint-count (+ (get checkpoint-count donation) u1))
          )
          (asserts! (not (is-eq (get current-status donation) status-delivered)) err-already-delivered)
          
          (let
            (
              (org-info (unwrap! (map-get? organizations { org-id: handler-org-id }) err-not-found))
            )
            (asserts! (get is-active org-info) err-organization-inactive)
          )
          
          (map-set checkpoints
            { checkpoint-id: new-checkpoint-id }
            {
              donation-id: donation-id,
              location-name: location-name,
              location-coordinates: location-coordinates,
              handler-org-id: handler-org-id,
              handler-principal: tx-sender,
              timestamp: stacks-block-height,
              notes: notes,
              temperature: temperature,
              checkpoint-type: checkpoint-type
            }
          )
          
          (map-set donation-checkpoints
            { donation-id: donation-id, index: new-checkpoint-count }
            { checkpoint-id: new-checkpoint-id }
          )
          
          (map-set donations
            { donation-id: donation-id }
            (merge donation {
              current-location: location-name,
              current-status: status-at-checkpoint,
              current-handler: handler-org-id,
              checkpoint-count: new-checkpoint-count
            })
          )
          
          (increment-org-handled-count handler-org-id)
          (var-set checkpoint-nonce new-checkpoint-id)
          (ok new-checkpoint-id)
        )
      err-not-found
    )
  )
)

(define-public (mark-delivered (donation-id uint) (delivery-notes (string-ascii 200)))
  (let
    (
      (org-lookup (map-get? organization-by-principal { wallet: tx-sender }))
    )
    (asserts! (is-some org-lookup) err-unauthorized)
    
    (match (map-get? donations { donation-id: donation-id })
      donation
        (begin
          (asserts! (not (is-eq (get current-status donation) status-delivered)) err-already-delivered)
          
          (map-set donations
            { donation-id: donation-id }
            (merge donation {
              current-status: status-delivered,
              delivered-at: stacks-block-height
            })
          )
          
          (var-set total-delivered-count (+ (var-get total-delivered-count) u1))
          
          (match org-lookup
            org-ref
              (let ((org-id (get org-id org-ref)))
                (match (map-get? organization-statistics { org-id: org-id })
                  stats
                    (map-set organization-statistics
                      { org-id: org-id }
                      (merge stats { total-delivered: (+ (get total-delivered stats) u1) })
                    )
                  true
                )
              )
            true
          )
          
          (ok true)
        )
      err-not-found
    )
  )
)

(define-public (flag-issue (donation-id uint) (issue-description (string-ascii 200)))
  (let
    (
      (org-lookup (map-get? organization-by-principal { wallet: tx-sender }))
    )
    (asserts! (is-some org-lookup) err-unauthorized)
    
    (match (map-get? donations { donation-id: donation-id })
      donation
        (begin
          (asserts! (not (is-eq (get current-status donation) status-delivered)) err-already-delivered)
          
          (map-set donations
            { donation-id: donation-id }
            (merge donation {
              current-status: status-issue-flagged,
              issue-description: issue-description,
              has-active-issue: true
            })
          )
          
          (match org-lookup
            org-ref
              (let ((org-id (get org-id org-ref)))
                (match (map-get? organization-statistics { org-id: org-id })
                  stats
                    (map-set organization-statistics
                      { org-id: org-id }
                      (merge stats { issues-reported: (+ (get issues-reported stats) u1) })
                    )
                  true
                )
              )
            true
          )
          
          (ok true)
        )
      err-not-found
    )
  )
)

(define-public (resolve-issue (donation-id uint) (resolution-notes (string-ascii 200)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (match (map-get? donations { donation-id: donation-id })
      donation
        (begin
          (asserts! (get has-active-issue donation) err-no-issue-flagged)
          
          (map-set donations
            { donation-id: donation-id }
            (merge donation {
              current-status: status-in-transit,
              has-active-issue: false
            })
          )
          
          (ok true)
        )
      err-not-found
    )
  )
)

(define-public (update-donation-status (donation-id uint) (new-status uint))
  (let
    (
      (org-lookup (map-get? organization-by-principal { wallet: tx-sender }))
    )
    (asserts! (is-some org-lookup) err-unauthorized)
    (asserts! (is-valid-status new-status) err-invalid-status)
    
    (match (map-get? donations { donation-id: donation-id })
      donation
        (begin
          (asserts! (not (is-eq (get current-status donation) status-delivered)) err-already-delivered)
          
          (map-set donations
            { donation-id: donation-id }
            (merge donation { current-status: new-status })
          )
          
          (ok true)
        )
      err-not-found
    )
  )
)

(define-public (transfer-handling
  (donation-id uint)
  (new-handler-org-id uint)
  (transfer-notes (string-ascii 200))
)
  (let
    (
      (org-lookup (map-get? organization-by-principal { wallet: tx-sender }))
    )
    (asserts! (is-some org-lookup) err-unauthorized)
    
    (match (map-get? donations { donation-id: donation-id })
      donation
        (begin
          (asserts! (not (is-eq (get current-status donation) status-delivered)) err-already-delivered)
          
          (match (map-get? organizations { org-id: new-handler-org-id })
            new-org
              (begin
                (asserts! (get is-active new-org) err-organization-inactive)
                
                (map-set donations
                  { donation-id: donation-id }
                  (merge donation { current-handler: new-handler-org-id })
                )
                
                (ok true)
              )
            err-not-found
          )
        )
      err-not-found
    )
  )
)

;; title: logistics-tracker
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

