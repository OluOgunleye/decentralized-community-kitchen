;; Community Kitchen Manager Smart Contract
;; Manages kitchen scheduling, meal programs, volunteers, food safety, and nutrition education

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-time-conflict (err u105))
(define-constant err-invalid-input (err u106))
(define-constant err-capacity-exceeded (err u107))

;; Data Variables
(define-data-var next-booking-id uint u1)
(define-data-var next-meal-program-id uint u1)
(define-data-var next-volunteer-id uint u1)
(define-data-var next-inspection-id uint u1)
(define-data-var next-class-id uint u1)
(define-data-var next-event-id uint u1)
(define-data-var total-bookings uint u0)
(define-data-var total-volunteers uint u0)
(define-data-var total-meals-served uint u0)

;; Kitchen Facilities
(define-map kitchen-facilities
  uint
  {
    facility-name: (string-ascii 100),
    capacity: uint,
    equipment-list: (list 10 (string-ascii 50)),
    status: (string-ascii 20),
    certification-level: (string-ascii 30),
    location: (string-ascii 100)
  }
)

;; Kitchen Bookings
(define-map kitchen-bookings
  uint
  {
    facility-id: uint,
    booked-by: principal,
    start-time: uint,
    end-time: uint,
    purpose: (string-ascii 200),
    status: (string-ascii 20),
    participants: uint,
    checked-in: bool,
    checked-out: bool
  }
)

;; Meal Programs
(define-map meal-programs
  uint
  {
    program-name: (string-ascii 100),
    organizer: principal,
    meal-type: (string-ascii 50),
    serving-schedule: (string-ascii 200),
    target-servings: uint,
    actual-servings: uint,
    dietary-options: (list 5 (string-ascii 50)),
    status: (string-ascii 20),
    start-date: uint,
    end-date: uint
  }
)

;; Meal Service Records
(define-map meal-services
  uint
  {
    program-id: uint,
    service-date: uint,
    meals-served: uint,
    volunteers-present: uint,
    feedback-score: uint,
    notes: (string-ascii 300)
  }
)

;; Volunteers
(define-map volunteers
  uint
  {
    address: principal,
    name: (string-ascii 100),
    skills: (list 5 (string-ascii 50)),
    certifications: (list 5 (string-ascii 50)),
    total-hours: uint,
    programs-participated: uint,
    safety-training-date: uint,
    status: (string-ascii 20),
    rating: uint
  }
)

;; Volunteer address mapping
(define-map volunteer-addresses principal uint)

;; Volunteer Shifts
(define-map volunteer-shifts
  uint
  {
    volunteer-id: uint,
    program-id: uint,
    shift-date: uint,
    hours-worked: uint,
    tasks-completed: (list 5 (string-ascii 100)),
    signed-in: bool,
    signed-out: bool
  }
)

;; Food Safety Inspections
(define-map safety-inspections
  uint
  {
    facility-id: uint,
    inspector: principal,
    inspection-date: uint,
    compliance-score: uint,
    issues-found: (list 10 (string-ascii 100)),
    corrective-actions: (string-ascii 300),
    passed: bool,
    next-inspection-due: uint
  }
)

;; Safety Incidents
(define-map safety-incidents
  uint
  {
    facility-id: uint,
    reported-by: principal,
    incident-date: uint,
    incident-type: (string-ascii 50),
    description: (string-ascii 300),
    severity: uint,
    resolved: bool,
    resolution-notes: (string-ascii 200)
  }
)

;; Nutrition Education Classes
(define-map education-classes
  uint
  {
    class-title: (string-ascii 100),
    instructor: principal,
    description: (string-ascii 300),
    max-participants: uint,
    enrolled-count: uint,
    schedule: (string-ascii 200),
    status: (string-ascii 20),
    skill-level: (string-ascii 20)
  }
)

;; Class Enrollments
(define-map class-enrollments
  { class-id: uint, participant: principal }
  {
    enrolled-date: uint,
    attendance-count: uint,
    completion-status: (string-ascii 20),
    certificate-earned: bool
  }
)

;; Community Events
(define-map community-events
  uint
  {
    event-name: (string-ascii 100),
    event-type: (string-ascii 50),
    organizer: principal,
    event-date: uint,
    max-attendees: uint,
    registered-count: uint,
    status: (string-ascii 20),
    description: (string-ascii 300)
  }
)

;; Event Registrations
(define-map event-registrations
  { event-id: uint, attendee: principal }
  {
    registered-at: uint,
    attended: bool,
    feedback: (string-ascii 200)
  }
)

;; Read-only functions

(define-read-only (get-booking (booking-id uint))
  (map-get? kitchen-bookings booking-id)
)

(define-read-only (get-meal-program (program-id uint))
  (map-get? meal-programs program-id)
)

(define-read-only (get-volunteer (volunteer-id uint))
  (map-get? volunteers volunteer-id)
)

(define-read-only (get-volunteer-by-address (address principal))
  (match (map-get? volunteer-addresses address)
    volunteer-id (map-get? volunteers volunteer-id)
    none
  )
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? safety-inspections inspection-id)
)

(define-read-only (get-education-class (class-id uint))
  (map-get? education-classes class-id)
)

(define-read-only (get-event (event-id uint))
  (map-get? community-events event-id)
)

(define-read-only (get-enrollment (class-id uint) (participant principal))
  (map-get? class-enrollments { class-id: class-id, participant: participant })
)

(define-read-only (get-statistics)
  {
    total-bookings: (var-get total-bookings),
    total-volunteers: (var-get total-volunteers),
    total-meals-served: (var-get total-meals-served)
  }
)

;; Public functions

;; Kitchen Booking Management
(define-public (book-kitchen
  (facility-id uint)
  (start-time uint)
  (end-time uint)
  (purpose (string-ascii 200))
  (participants uint)
)
  (let
    (
      (booking-id (var-get next-booking-id))
    )
    (asserts! (< start-time end-time) err-invalid-input)
    
    (map-set kitchen-bookings booking-id
      {
        facility-id: facility-id,
        booked-by: tx-sender,
        start-time: start-time,
        end-time: end-time,
        purpose: purpose,
        status: "confirmed",
        participants: participants,
        checked-in: false,
        checked-out: false
      }
    )
    
    (var-set next-booking-id (+ booking-id u1))
    (var-set total-bookings (+ (var-get total-bookings) u1))
    
    (ok booking-id)
  )
)

(define-public (check-in-booking (booking-id uint))
  (let
    (
      (booking (unwrap! (map-get? kitchen-bookings booking-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get booked-by booking)) err-unauthorized)
    (asserts! (is-eq (get status booking) "confirmed") err-invalid-status)
    
    (map-set kitchen-bookings booking-id
      (merge booking { checked-in: true })
    )
    
    (ok true)
  )
)

(define-public (check-out-booking (booking-id uint))
  (let
    (
      (booking (unwrap! (map-get? kitchen-bookings booking-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get booked-by booking)) err-unauthorized)
    (asserts! (get checked-in booking) err-invalid-status)
    
    (map-set kitchen-bookings booking-id
      (merge booking {
        checked-out: true,
        status: "completed"
      })
    )
    
    (ok true)
  )
)

;; Meal Program Management
(define-public (create-meal-program
  (name (string-ascii 100))
  (meal-type (string-ascii 50))
  (schedule (string-ascii 200))
  (target-servings uint)
  (dietary-options (list 5 (string-ascii 50)))
  (duration uint)
)
  (let
    (
      (program-id (var-get next-meal-program-id))
    )
    (map-set meal-programs program-id
      {
        program-name: name,
        organizer: tx-sender,
        meal-type: meal-type,
        serving-schedule: schedule,
        target-servings: target-servings,
        actual-servings: u0,
        dietary-options: dietary-options,
        status: "active",
        start-date: burn-block-height,
        end-date: (+ burn-block-height duration)
      }
    )
    
    (var-set next-meal-program-id (+ program-id u1))
    
    (ok program-id)
  )
)

(define-public (record-meal-service
  (program-id uint)
  (meals-served uint)
  (volunteers-present uint)
  (feedback-score uint)
)
  (let
    (
      (program (unwrap! (map-get? meal-programs program-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get organizer program)) err-unauthorized)
    
    (map-set meal-programs program-id
      (merge program {
        actual-servings: (+ (get actual-servings program) meals-served)
      })
    )
    
    (var-set total-meals-served (+ (var-get total-meals-served) meals-served))
    
    (ok true)
  )
)

;; Volunteer Management
(define-public (register-volunteer
  (name (string-ascii 100))
  (skills (list 5 (string-ascii 50)))
)
  (let
    (
      (volunteer-id (var-get next-volunteer-id))
      (existing-id (map-get? volunteer-addresses tx-sender))
    )
    (asserts! (is-none existing-id) err-already-exists)
    
    (map-set volunteers volunteer-id
      {
        address: tx-sender,
        name: name,
        skills: skills,
        certifications: (list),
        total-hours: u0,
        programs-participated: u0,
        safety-training-date: u0,
        status: "active",
        rating: u0
      }
    )
    
    (map-set volunteer-addresses tx-sender volunteer-id)
    (var-set next-volunteer-id (+ volunteer-id u1))
    (var-set total-volunteers (+ (var-get total-volunteers) u1))
    
    (ok volunteer-id)
  )
)

(define-public (complete-safety-training (volunteer-id uint))
  (let
    (
      (volunteer (unwrap! (map-get? volunteers volunteer-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get address volunteer)) err-unauthorized)
    
    (map-set volunteers volunteer-id
      (merge volunteer { safety-training-date: burn-block-height })
    )
    
    (ok true)
  )
)

;; Food Safety Management
(define-public (conduct-inspection
  (facility-id uint)
  (compliance-score uint)
  (issues (list 10 (string-ascii 100)))
  (corrective-actions (string-ascii 300))
)
  (let
    (
      (inspection-id (var-get next-inspection-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= compliance-score u100) err-invalid-input)
    
    (map-set safety-inspections inspection-id
      {
        facility-id: facility-id,
        inspector: tx-sender,
        inspection-date: burn-block-height,
        compliance-score: compliance-score,
        issues-found: issues,
        corrective-actions: corrective-actions,
        passed: (>= compliance-score u75),
        next-inspection-due: (+ burn-block-height u2160)
      }
    )
    
    (var-set next-inspection-id (+ inspection-id u1))
    
    (ok inspection-id)
  )
)

;; Nutrition Education
(define-public (create-education-class
  (title (string-ascii 100))
  (description (string-ascii 300))
  (max-participants uint)
  (schedule (string-ascii 200))
  (skill-level (string-ascii 20))
)
  (let
    (
      (class-id (var-get next-class-id))
    )
    (map-set education-classes class-id
      {
        class-title: title,
        instructor: tx-sender,
        description: description,
        max-participants: max-participants,
        enrolled-count: u0,
        schedule: schedule,
        status: "open",
        skill-level: skill-level
      }
    )
    
    (var-set next-class-id (+ class-id u1))
    
    (ok class-id)
  )
)

(define-public (enroll-in-class (class-id uint))
  (let
    (
      (class (unwrap! (map-get? education-classes class-id) err-not-found))
      (existing-enrollment (map-get? class-enrollments { class-id: class-id, participant: tx-sender }))
    )
    (asserts! (is-none existing-enrollment) err-already-exists)
    (asserts! (is-eq (get status class) "open") err-invalid-status)
    (asserts! (< (get enrolled-count class) (get max-participants class)) err-capacity-exceeded)
    
    (map-set class-enrollments
      { class-id: class-id, participant: tx-sender }
      {
        enrolled-date: burn-block-height,
        attendance-count: u0,
        completion-status: "enrolled",
        certificate-earned: false
      }
    )
    
    (map-set education-classes class-id
      (merge class {
        enrolled-count: (+ (get enrolled-count class) u1)
      })
    )
    
    (ok true)
  )
)

;; Community Events
(define-public (create-event
  (name (string-ascii 100))
  (event-type (string-ascii 50))
  (event-date uint)
  (max-attendees uint)
  (description (string-ascii 300))
)
  (let
    (
      (event-id (var-get next-event-id))
    )
    (map-set community-events event-id
      {
        event-name: name,
        event-type: event-type,
        organizer: tx-sender,
        event-date: event-date,
        max-attendees: max-attendees,
        registered-count: u0,
        status: "open",
        description: description
      }
    )
    
    (var-set next-event-id (+ event-id u1))
    
    (ok event-id)
  )
)

(define-public (register-for-event (event-id uint))
  (let
    (
      (event (unwrap! (map-get? community-events event-id) err-not-found))
      (existing-registration (map-get? event-registrations { event-id: event-id, attendee: tx-sender }))
    )
    (asserts! (is-none existing-registration) err-already-exists)
    (asserts! (is-eq (get status event) "open") err-invalid-status)
    (asserts! (< (get registered-count event) (get max-attendees event)) err-capacity-exceeded)
    
    (map-set event-registrations
      { event-id: event-id, attendee: tx-sender }
      {
        registered-at: burn-block-height,
        attended: false,
        feedback: ""
      }
    )
    
    (map-set community-events event-id
      (merge event {
        registered-count: (+ (get registered-count event) u1)
      })
    )
    
    (ok true)
  )
)

