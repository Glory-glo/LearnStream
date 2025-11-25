;; title: LearnStream
;; version: 1.0.0
;; summary: Smart contract for online course platform and educational content access
;; description: LearnStream enables instructors to create courses, students to enroll,
;; and manages access to educational content on the Stacks blockchain

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-enrolled (err u104))
(define-constant err-not-enrolled (err u105))
(define-constant err-course-inactive (err u106))
(define-constant err-invalid-price (err u107))
(define-constant err-payment-failed (err u108))
(define-constant err-already-completed (err u109))

;; data vars
;;
(define-data-var course-id-nonce uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; data maps
;;

;; Course data structure
(define-map courses
    uint ;; course-id
    {
        instructor: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        price: uint,
        is-active: bool,
        total-enrolled: uint,
        created-at: uint
    }
)

;; Enrollment tracking
(define-map enrollments
    { course-id: uint, student: principal }
    {
        enrolled-at: uint,
        completed: bool,
        completion-date: (optional uint),
        progress: uint ;; percentage 0-100
    }
)

;; Instructor verification
(define-map instructors
    principal
    {
        verified: bool,
        total-courses: uint,
        total-students: uint
    }
)

;; Course content access (simplified - stores content hashes)
(define-map course-content
    { course-id: uint, module-id: uint }
    {
        content-hash: (string-ascii 64), ;; IPFS hash or similar
        title: (string-ascii 100),
        is-free-preview: bool
    }
)

;; Student progress tracking
(define-map module-completions
    { course-id: uint, student: principal, module-id: uint }
    bool
)

;; Revenue tracking
(define-map instructor-earnings
    principal
    uint
)

;; public functions
;;

;; Register as an instructor
(define-public (register-as-instructor)
    (let
        (
            (existing-instructor (map-get? instructors tx-sender))
        )
        (if (is-some existing-instructor)
            err-already-exists
            (begin
                (map-set instructors tx-sender {
                    verified: true,
                    total-courses: u0,
                    total-students: u0
                })
                (ok true)
            )
        )
    )
)

;; Create a new course
(define-public (create-course (title (string-ascii 100))
                               (description (string-utf8 500))
                               (price uint))
    (let
        (
            (new-course-id (+ (var-get course-id-nonce) u1))
            (instructor-data (map-get? instructors tx-sender))
        )
        ;; Check if instructor is registered
        (asserts! (is-some instructor-data) err-unauthorized)
        (asserts! (> price u0) err-invalid-price)

        ;; Create the course
        (map-set courses new-course-id {
            instructor: tx-sender,
            title: title,
            description: description,
            price: price,
            is-active: true,
            total-enrolled: u0,
            created-at: stacks-block-height
        })

        ;; Update instructor stats
        (match instructor-data
            instructor-info
                (map-set instructors tx-sender
                    (merge instructor-info { total-courses: (+ (get total-courses instructor-info) u1) })
                )
            false
        )

        ;; Increment course ID nonce
        (var-set course-id-nonce new-course-id)

        (ok new-course-id)
    )
)

;; Add content module to a course
(define-public (add-course-module (course-id uint)
                                   (module-id uint)
                                   (content-hash (string-ascii 64))
                                   (module-title (string-ascii 100))
                                   (is-free-preview bool))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
        )
        ;; Only course instructor can add modules
        (asserts! (is-eq tx-sender (get instructor course)) err-unauthorized)

        (map-set course-content
            { course-id: course-id, module-id: module-id }
            {
                content-hash: content-hash,
                title: module-title,
                is-free-preview: is-free-preview
            }
        )
        (ok true)
    )
)

;; Enroll in a course
(define-public (enroll-in-course (course-id uint))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
            (existing-enrollment (map-get? enrollments { course-id: course-id, student: tx-sender }))
            (course-price (get price course))
            (platform-fee (/ (* course-price (var-get platform-fee-percentage)) u100))
            (instructor-payment (- course-price platform-fee))
        )
        ;; Check course is active
        (asserts! (get is-active course) err-course-inactive)

        ;; Check not already enrolled
        (asserts! (is-none existing-enrollment) err-already-enrolled)

        ;; Transfer payment to instructor (platform fee would go to contract owner)
        (try! (stx-transfer? instructor-payment tx-sender (get instructor course)))
        (try! (stx-transfer? platform-fee tx-sender contract-owner))

        ;; Create enrollment
        (map-set enrollments
            { course-id: course-id, student: tx-sender }
            {
                enrolled-at: stacks-block-height,
                completed: false,
                completion-date: none,
                progress: u0
            }
        )

        ;; Update course enrollment count
        (map-set courses course-id
            (merge course { total-enrolled: (+ (get total-enrolled course) u1) })
        )

        ;; Update instructor earnings and stats
        (let
            (
                (current-earnings (default-to u0 (map-get? instructor-earnings (get instructor course))))
                (instructor-data (unwrap! (map-get? instructors (get instructor course)) err-not-found))
            )
            (map-set instructor-earnings (get instructor course) (+ current-earnings instructor-payment))
            (map-set instructors (get instructor course)
                (merge instructor-data { total-students: (+ (get total-students instructor-data) u1) })
            )
        )

        (ok true)
    )
)

;; Mark a module as completed
(define-public (complete-module (course-id uint) (module-id uint))
    (let
        (
            (enrollment (unwrap! (map-get? enrollments { course-id: course-id, student: tx-sender }) err-not-enrolled))
            (module (unwrap! (map-get? course-content { course-id: course-id, module-id: module-id }) err-not-found))
        )
        ;; Mark module as completed
        (map-set module-completions
            { course-id: course-id, student: tx-sender, module-id: module-id }
            true
        )

        (ok true)
    )
)

;; Mark entire course as completed
(define-public (complete-course (course-id uint))
    (let
        (
            (enrollment (unwrap! (map-get? enrollments { course-id: course-id, student: tx-sender }) err-not-enrolled))
        )
        (asserts! (not (get completed enrollment)) err-already-completed)

        (map-set enrollments
            { course-id: course-id, student: tx-sender }
            (merge enrollment {
                completed: true,
                completion-date: (some stacks-block-height),
                progress: u100
            })
        )

        (ok true)
    )
)

;; Update course status (activate/deactivate)
(define-public (toggle-course-status (course-id uint))
    (let
        (
            (course (unwrap! (map-get? courses course-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get instructor course)) err-unauthorized)

        (map-set courses course-id
            (merge course { is-active: (not (get is-active course)) })
        )

        (ok true)
    )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-percentage u100) err-invalid-price)
        (var-set platform-fee-percentage new-fee-percentage)
        (ok true)
    )
)

;; read only functions
;;

;; Get course details
(define-read-only (get-course (course-id uint))
    (map-get? courses course-id)
)

;; Get enrollment status
(define-read-only (get-enrollment (course-id uint) (student principal))
    (map-get? enrollments { course-id: course-id, student: student })
)

;; Check if student has access to content
(define-read-only (has-content-access (course-id uint) (student principal) (module-id uint))
    (let
        (
            (enrollment (map-get? enrollments { course-id: course-id, student: student }))
            (module (map-get? course-content { course-id: course-id, module-id: module-id }))
        )
        (match module
            module-data
                (if (get is-free-preview module-data)
                    true
                    (is-some enrollment)
                )
            false
        )
    )
)

;; Get module completion status
(define-read-only (is-module-completed (course-id uint) (student principal) (module-id uint))
    (default-to false (map-get? module-completions { course-id: course-id, student: student, module-id: module-id }))
)

;; Get instructor details
(define-read-only (get-instructor (instructor principal))
    (map-get? instructors instructor)
)

;; Get instructor earnings
(define-read-only (get-instructor-earnings (instructor principal))
    (ok (default-to u0 (map-get? instructor-earnings instructor)))
)

;; Get course content/module
(define-read-only (get-course-module (course-id uint) (module-id uint))
    (map-get? course-content { course-id: course-id, module-id: module-id })
)

;; Get current platform fee
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; private functions
;;
