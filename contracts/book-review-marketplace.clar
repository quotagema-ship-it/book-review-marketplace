;; Book Review Marketplace Smart Contract
;; A decentralized platform for writers and reviewers to exchange reputation tokens

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-invalid-rating (err u106))
(define-constant err-already-reviewed (err u107))
(define-constant err-invalid-price (err u108))
(define-constant err-transfer-failed (err u109))

;; Data Variables
(define-data-var book-counter uint u0)
(define-data-var review-counter uint u0)
(define-data-var listing-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var review-reward uint u500000) ;; 0.5 STX per review
(define-data-var platform-balance uint u0)

;; Data Maps
(define-map books
  { book-id: uint }
  {
    author: principal,
    title: (string-ascii 100),
    genre: (string-ascii 50),
    description: (string-utf8 500),
    price: uint,
    review-count: uint,
    total-rating: uint,
    active: bool,
    created-at: uint
  }
)

(define-map reviews
  { review-id: uint }
  {
    book-id: uint,
    reviewer: principal,
    content: (string-utf8 1000),
    rating: uint,
    helpful-count: uint,
    created-at: uint
  }
)

(define-map user-reviews
  { user: principal, book-id: uint }
  { review-id: uint, submitted: bool }
)

(define-map reputation
  { user: principal }
  {
    total-points: uint,
    review-count: uint,
    books-published: uint,
    member-since: uint
  }
)

(define-map user-balances
  { user: principal }
  { balance: uint }
)

;; Private Functions
(define-private (add-reputation-points (user principal) (points uint))
  (let
    (
      (current-rep (default-to 
        { total-points: u0, review-count: u0, books-published: u0, member-since: stacks-block-height }
        (map-get? reputation { user: user })
      ))
    )
    (map-set reputation
      { user: user }
      (merge current-rep { total-points: (+ (get total-points current-rep) points) })
    )
  )
)

(define-private (increment-review-count (user principal))
  (let
    (
      (current-rep (default-to 
        { total-points: u0, review-count: u0, books-published: u0, member-since: stacks-block-height }
        (map-get? reputation { user: user })
      ))
    )
    (map-set reputation
      { user: user }
      (merge current-rep { review-count: (+ (get review-count current-rep) u1) })
    )
  )
)

(define-private (increment-books-published (user principal))
  (let
    (
      (current-rep (default-to 
        { total-points: u0, review-count: u0, books-published: u0, member-since: stacks-block-height }
        (map-get? reputation { user: user })
      ))
    )
    (map-set reputation
      { user: user }
      (merge current-rep { books-published: (+ (get books-published current-rep) u1) })
    )
  )
)

(define-private (add-to-user-balance (user principal) (amount uint))
  (let
    (
      (current-balance (default-to { balance: u0 } (map-get? user-balances { user: user })))
    )
    (map-set user-balances
      { user: user }
      { balance: (+ (get balance current-balance) amount) }
    )
  )
)

(define-private (deduct-from-user-balance (user principal) (amount uint))
  (let
    (
      (current-balance (default-to { balance: u0 } (map-get? user-balances { user: user })))
    )
    (if (>= (get balance current-balance) amount)
      (begin
        (map-set user-balances
          { user: user }
          { balance: (- (get balance current-balance) amount) }
        )
        (ok true)
      )
      err-insufficient-balance
    )
  )
)

;; Public Functions

;; Register a new user in the system
(define-public (register-user)
  (let
    (
      (user tx-sender)
    )
    (if (is-none (map-get? reputation { user: user }))
      (begin
        (map-set reputation
          { user: user }
          {
            total-points: u0,
            review-count: u0,
            books-published: u0,
            member-since: stacks-block-height
          }
        )
        (map-set user-balances
          { user: user }
          { balance: u0 }
        )
        (ok true)
      )
      err-already-exists
    )
  )
)

;; List a new book on the marketplace
(define-public (list-book (title (string-ascii 100)) (genre (string-ascii 50)) 
                          (description (string-utf8 500)) (price uint))
  (let
    (
      (book-id (+ (var-get book-counter) u1))
      (author tx-sender)
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len genre) u0) err-invalid-input)
    (asserts! (>= price u0) err-invalid-price)
    
    ;; Transfer listing fee from author
    (try! (stx-transfer? (var-get listing-fee) author (as-contract tx-sender)))
    
    ;; Update platform balance
    (var-set platform-balance (+ (var-get platform-balance) (var-get listing-fee)))
    
    ;; Create book entry
    (map-set books
      { book-id: book-id }
      {
        author: author,
        title: title,
        genre: genre,
        description: description,
        price: price,
        review-count: u0,
        total-rating: u0,
        active: true,
        created-at: stacks-block-height
      }
    )
    
    ;; Update counters and reputation
    (var-set book-counter book-id)
    (increment-books-published author)
    (add-reputation-points author u10)
    
    (ok book-id)
  )
)

;; Submit a review for a book
(define-public (submit-review (book-id uint) (content (string-utf8 1000)) (rating uint))
  (let
    (
      (reviewer tx-sender)
      (review-id (+ (var-get review-counter) u1))
      (book-data (unwrap! (map-get? books { book-id: book-id }) err-not-found))
    )
    ;; Validations
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (> (len content) u0) err-invalid-input)
    (asserts! (not (is-eq reviewer (get author book-data))) err-unauthorized)
    (asserts! (is-none (map-get? user-reviews { user: reviewer, book-id: book-id })) err-already-reviewed)
    
    ;; Create review
    (map-set reviews
      { review-id: review-id }
      {
        book-id: book-id,
        reviewer: reviewer,
        content: content,
        rating: rating,
        helpful-count: u0,
        created-at: stacks-block-height
      }
    )
    
    ;; Mark user as having reviewed this book
    (map-set user-reviews
      { user: reviewer, book-id: book-id }
      { review-id: review-id, submitted: true }
    )
    
    ;; Update book stats
    (map-set books
      { book-id: book-id }
      (merge book-data {
        review-count: (+ (get review-count book-data) u1),
        total-rating: (+ (get total-rating book-data) rating)
      })
    )
    
    ;; Reward reviewer
    (add-to-user-balance reviewer (var-get review-reward))
    (add-reputation-points reviewer u5)
    (increment-review-count reviewer)
    
    (ok review-id)
  )
)

;; Withdraw earned tokens
(define-public (withdraw-tokens (amount uint))
  (let
    (
      (user tx-sender)
    )
    (try! (deduct-from-user-balance user amount))
    (as-contract (stx-transfer? amount tx-sender user))
  )
)

;; Update book status (active/inactive)
(define-public (update-book-status (book-id uint) (active bool))
  (let
    (
      (book-data (unwrap! (map-get? books { book-id: book-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get author book-data)) err-unauthorized)
    
    (map-set books
      { book-id: book-id }
      (merge book-data { active: active })
    )
    
    (ok true)
  )
)

;; Mark a review as helpful
(define-public (mark-review-helpful (review-id uint))
  (let
    (
      (review-data (unwrap! (map-get? reviews { review-id: review-id }) err-not-found))
    )
    (map-set reviews
      { review-id: review-id }
      (merge review-data { helpful-count: (+ (get helpful-count review-data) u1) })
    )
    
    (ok true)
  )
)

;; Update listing fee (owner only)
(define-public (update-listing-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set listing-fee new-fee)
    (ok true)
  )
)

;; Update review reward (owner only)
(define-public (update-review-reward (new-reward uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set review-reward new-reward)
    (ok true)
  )
)

;; Read-Only Functions

;; Get book details
(define-read-only (get-book (book-id uint))
  (map-get? books { book-id: book-id })
)

;; Get review details
(define-read-only (get-review (review-id uint))
  (map-get? reviews { review-id: review-id })
)

;; Get user reputation
(define-read-only (get-reputation (user principal))
  (map-get? reputation { user: user })
)

;; Get user balance
(define-read-only (get-user-balance (user principal))
  (map-get? user-balances { user: user })
)

;; Check if user has reviewed a book
(define-read-only (has-user-reviewed (user principal) (book-id uint))
  (map-get? user-reviews { user: user, book-id: book-id })
)

;; Get average rating for a book
(define-read-only (get-average-rating (book-id uint))
  (match (map-get? books { book-id: book-id })
    book-data
      (if (> (get review-count book-data) u0)
        (ok (/ (get total-rating book-data) (get review-count book-data)))
        (ok u0)
      )
    err-not-found
  )
)

;; Get total books count
(define-read-only (get-total-books)
  (ok (var-get book-counter))
)

;; Get total reviews count
(define-read-only (get-total-reviews)
  (ok (var-get review-counter))
)

;; Get current listing fee
(define-read-only (get-listing-fee)
  (ok (var-get listing-fee))
)

;; Get current review reward
(define-read-only (get-review-reward)
  (ok (var-get review-reward))
)

;; Get platform balance
(define-read-only (get-platform-balance)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-get platform-balance))
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: book-review-marketplace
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

