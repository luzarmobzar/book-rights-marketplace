;; Book Publishing Rights Marketplace
;; A decentralized platform for tokenizing and trading literary work rights

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-not-for-sale (err u106))
(define-constant err-expired (err u107))
(define-constant err-invalid-royalty (err u108))
(define-constant err-invalid-duration (err u109))
(define-constant err-already-licensed (err u110))
(define-constant err-invalid-parameters (err u111))

;; Data Variables
(define-data-var next-author-id uint u1)
(define-data-var next-book-id uint u1)
(define-data-var next-rights-id uint u1)
(define-data-var next-license-id uint u1)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% in basis points

;; Data Maps

;; Author registry
(define-map authors
  principal
  {
    author-id: uint,
    name: (string-ascii 100),
    registered-at: uint,
    total-books: uint,
    total-earnings: uint,
    verified: bool
  }
)

;; Book registry
(define-map books
  uint
  {
    author: principal,
    title: (string-utf8 200),
    isbn: (string-ascii 20),
    publication-year: uint,
    genre: (string-ascii 50),
    registered-at: uint,
    total-rights-created: uint
  }
)

;; Rights tokens
(define-map rights-tokens
  uint
  {
    book-id: uint,
    rights-type: (string-ascii 50),
    territory: (string-ascii 100),
    language: (string-ascii 50),
    duration-blocks: uint,
    created-at: uint,
    original-owner: principal,
    current-owner: principal,
    is-exclusive: bool,
    royalty-percentage: uint,
    listed-price: (optional uint),
    is-active: bool
  }
)

;; Licenses issued
(define-map licenses
  uint
  {
    rights-id: uint,
    licensee: principal,
    granted-at: uint,
    expires-at: uint,
    purchase-price: uint,
    is-active: bool
  }
)

;; Royalty balances
(define-map royalty-balances
  principal
  { accumulated: uint }
)

;; Book ownership tracking
(define-map book-ownership
  { book-id: uint }
  { owner: principal }
)

;; Rights marketplace listings
(define-map rights-listings
  uint
  {
    seller: principal,
    price: uint,
    listed-at: uint,
    is-available: bool
  }
)

;; Author to books mapping
(define-map author-books
  { author: principal, index: uint }
  { book-id: uint }
)

;; Book to rights mapping
(define-map book-rights
  { book-id: uint, index: uint }
  { rights-id: uint }
)

;; Helper Functions

;; Check if author is registered
(define-read-only (is-author-registered (author principal))
  (is-some (map-get? authors author))
)

;; Get author info
(define-read-only (get-author-info (author principal))
  (map-get? authors author)
)

;; Get book details
(define-read-only (get-book-details (book-id uint))
  (map-get? books book-id)
)

;; Get rights token details
(define-read-only (get-rights-details (rights-id uint))
  (map-get? rights-tokens rights-id)
)

;; Get license details
(define-read-only (get-license-details (license-id uint))
  (map-get? licenses license-id)
)

;; Check if rights are expired
(define-read-only (is-rights-expired (rights-id uint))
  (match (map-get? rights-tokens rights-id)
    rights-data
      (let
        (
          (created (get created-at rights-data))
          (duration (get duration-blocks rights-data))
          (current-block stacks-block-height)
        )
        (> current-block (+ created duration))
      )
    false
  )
)

;; Get royalty balance
(define-read-only (get-royalty-balance (author principal))
  (default-to
    { accumulated: u0 }
    (map-get? royalty-balances author)
  )
)

;; Get rights listing
(define-read-only (get-rights-listing (rights-id uint))
  (map-get? rights-listings rights-id)
)

;; Check if book exists
(define-read-only (book-exists (book-id uint))
  (is-some (map-get? books book-id))
)

;; Get book owner
(define-read-only (get-book-owner (book-id uint))
  (map-get? book-ownership { book-id: book-id })
)

;; Public Functions

;; Register as author
(define-public (register-author (name (string-ascii 100)))
  (let
    (
      (author-principal tx-sender)
      (author-id (var-get next-author-id))
    )
    (asserts! (not (is-author-registered author-principal)) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-parameters)
    
    (map-set authors
      author-principal
      {
        author-id: author-id,
        name: name,
        registered-at: stacks-block-height,
        total-books: u0,
        total-earnings: u0,
        verified: false
      }
    )
    
    (var-set next-author-id (+ author-id u1))
    (ok author-id)
  )
)

;; Register a book
(define-public (register-book 
  (title (string-utf8 200))
  (isbn (string-ascii 20))
  (publication-year uint)
  (genre (string-ascii 50))
)
  (let
    (
      (author-principal tx-sender)
      (book-id (var-get next-book-id))
      (author-data (unwrap! (map-get? authors author-principal) err-unauthorized))
      (author-total-books (get total-books author-data))
    )
    (asserts! (> (len title) u0) err-invalid-parameters)
    (asserts! (> (len isbn) u0) err-invalid-parameters)
    (asserts! (> publication-year u1900) err-invalid-parameters)
    
    (map-set books
      book-id
      {
        author: author-principal,
        title: title,
        isbn: isbn,
        publication-year: publication-year,
        genre: genre,
        registered-at: stacks-block-height,
        total-rights-created: u0
      }
    )
    
    (map-set book-ownership
      { book-id: book-id }
      { owner: author-principal }
    )
    
    (map-set author-books
      { author: author-principal, index: author-total-books }
      { book-id: book-id }
    )
    
    (map-set authors
      author-principal
      (merge author-data { total-books: (+ author-total-books u1) })
    )
    
    (var-set next-book-id (+ book-id u1))
    (ok book-id)
  )
)

;; Create rights token
(define-public (create-rights-token
  (book-id uint)
  (rights-type (string-ascii 50))
  (territory (string-ascii 100))
  (language (string-ascii 50))
  (duration-blocks uint)
  (is-exclusive bool)
  (royalty-percentage uint)
)
  (let
    (
      (rights-id (var-get next-rights-id))
      (book-data (unwrap! (map-get? books book-id) err-not-found))
      (book-owner-data (unwrap! (map-get? book-ownership { book-id: book-id }) err-not-found))
      (book-total-rights (get total-rights-created book-data))
    )
    (asserts! (is-eq tx-sender (get owner book-owner-data)) err-unauthorized)
    (asserts! (> (len rights-type) u0) err-invalid-parameters)
    (asserts! (> duration-blocks u0) err-invalid-duration)
    (asserts! (<= royalty-percentage u10000) err-invalid-royalty)
    
    (map-set rights-tokens
      rights-id
      {
        book-id: book-id,
        rights-type: rights-type,
        territory: territory,
        language: language,
        duration-blocks: duration-blocks,
        created-at: stacks-block-height,
        original-owner: tx-sender,
        current-owner: tx-sender,
        is-exclusive: is-exclusive,
        royalty-percentage: royalty-percentage,
        listed-price: none,
        is-active: true
      }
    )
    
    (map-set book-rights
      { book-id: book-id, index: book-total-rights }
      { rights-id: rights-id }
    )
    
    (map-set books
      book-id
      (merge book-data { total-rights-created: (+ book-total-rights u1) })
    )
    
    (var-set next-rights-id (+ rights-id u1))
    (ok rights-id)
  )
)

;; List rights for sale
(define-public (list-rights (rights-id uint) (price uint))
  (let
    (
      (rights-data (unwrap! (map-get? rights-tokens rights-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get current-owner rights-data)) err-unauthorized)
    (asserts! (get is-active rights-data) err-expired)
    (asserts! (not (is-rights-expired rights-id)) err-expired)
    (asserts! (> price u0) err-invalid-price)
    
    (map-set rights-listings
      rights-id
      {
        seller: tx-sender,
        price: price,
        listed-at: stacks-block-height,
        is-available: true
      }
    )
    
    (map-set rights-tokens
      rights-id
      (merge rights-data { listed-price: (some price) })
    )
    
    (ok true)
  )
)

;; Purchase rights
(define-public (purchase-rights (rights-id uint))
  (let
    (
      (rights-data (unwrap! (map-get? rights-tokens rights-id) err-not-found))
      (listing-data (unwrap! (map-get? rights-listings rights-id) err-not-for-sale))
      (price (get price listing-data))
      (seller (get seller listing-data))
      (original-owner (get original-owner rights-data))
      (royalty-pct (get royalty-percentage rights-data))
      (platform-fee (/ (* price (var-get platform-fee-percentage)) u10000))
      (royalty-amount (/ (* price royalty-pct) u10000))
      (seller-amount (- (- price platform-fee) royalty-amount))
      (license-id (var-get next-license-id))
    )
    (asserts! (get is-available listing-data) err-not-for-sale)
    (asserts! (get is-active rights-data) err-expired)
    (asserts! (not (is-rights-expired rights-id)) err-expired)
    (asserts! (not (is-eq tx-sender seller)) err-unauthorized)
    
    ;; Transfer payment to seller
    (try! (stx-transfer? seller-amount tx-sender seller))
    
    ;; Transfer platform fee to contract owner
    (try! (stx-transfer? platform-fee tx-sender contract-owner))
    
    ;; Add royalty to original owner balance
    (let
      (
        (current-royalty-balance (get accumulated (get-royalty-balance original-owner)))
      )
      (map-set royalty-balances
        original-owner
        { accumulated: (+ current-royalty-balance royalty-amount) }
      )
    )
    
    ;; Update author earnings
    (match (map-get? authors original-owner)
      author-data
        (map-set authors
          original-owner
          (merge author-data { total-earnings: (+ (get total-earnings author-data) royalty-amount) })
        )
      false
    )
    
    ;; Transfer ownership
    (map-set rights-tokens
      rights-id
      (merge rights-data 
        { 
          current-owner: tx-sender,
          listed-price: none
        }
      )
    )
    
    ;; Mark listing as unavailable
    (map-set rights-listings
      rights-id
      (merge listing-data { is-available: false })
    )
    
    ;; Create license
    (map-set licenses
      license-id
      {
        rights-id: rights-id,
        licensee: tx-sender,
        granted-at: stacks-block-height,
        expires-at: (+ stacks-block-height (get duration-blocks rights-data)),
        purchase-price: price,
        is-active: true
      }
    )
    
    (var-set next-license-id (+ license-id u1))
    (ok license-id)
  )
)

;; Withdraw royalties
(define-public (withdraw-royalties)
  (let
    (
      (balance-data (get-royalty-balance tx-sender))
      (amount (get accumulated balance-data))
    )
    (asserts! (> amount u0) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (map-set royalty-balances
      tx-sender
      { accumulated: u0 }
    )
    
    (ok amount)
  )
)

;; Cancel rights listing
(define-public (cancel-listing (rights-id uint))
  (let
    (
      (rights-data (unwrap! (map-get? rights-tokens rights-id) err-not-found))
      (listing-data (unwrap! (map-get? rights-listings rights-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get seller listing-data)) err-unauthorized)
    
    (map-set rights-listings
      rights-id
      (merge listing-data { is-available: false })
    )
    
    (map-set rights-tokens
      rights-id
      (merge rights-data { listed-price: none })
    )
    
    (ok true)
  )
)

;; Update rights price
(define-public (update-listing-price (rights-id uint) (new-price uint))
  (let
    (
      (rights-data (unwrap! (map-get? rights-tokens rights-id) err-not-found))
      (listing-data (unwrap! (map-get? rights-listings rights-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get seller listing-data)) err-unauthorized)
    (asserts! (get is-available listing-data) err-not-for-sale)
    (asserts! (> new-price u0) err-invalid-price)
    
    (map-set rights-listings
      rights-id
      (merge listing-data { price: new-price })
    )
    
    (map-set rights-tokens
      rights-id
      (merge rights-data { listed-price: (some new-price) })
    )
    
    (ok true)
  )
)

;; Deactivate expired rights
(define-public (deactivate-rights (rights-id uint))
  (let
    (
      (rights-data (unwrap! (map-get? rights-tokens rights-id) err-not-found))
    )
    (asserts! (is-rights-expired rights-id) err-invalid-parameters)
    (asserts! (get is-active rights-data) err-invalid-parameters)
    
    (map-set rights-tokens
      rights-id
      (merge rights-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Verify author (admin only)
(define-public (verify-author (author principal))
  (let
    (
      (author-data (unwrap! (map-get? authors author) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authors
      author
      (merge author-data { verified: true })
    )
    
    (ok true)
  )
)

;; Update platform fee (admin only)
(define-public (update-platform-fee (new-fee-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percentage u1000) err-invalid-parameters)
    (var-set platform-fee-percentage new-fee-percentage)
    (ok true)
  )
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

;; Get total authors
(define-read-only (get-total-authors)
  (- (var-get next-author-id) u1)
)

;; Get total books
(define-read-only (get-total-books)
  (- (var-get next-book-id) u1)
)

;; Get total rights
(define-read-only (get-total-rights)
  (- (var-get next-rights-id) u1)
)

;; Get total licenses
(define-read-only (get-total-licenses)
  (- (var-get next-license-id) u1)
)

;; title: book-rights-marketplace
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

