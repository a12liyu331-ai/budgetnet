;; BudgetNet - Open Budget Tracker Smart Contract
;; A transparent public fund expenditure dashboard for government accountability

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_BUDGET_NOT_FOUND (err u101))
(define-constant ERR_EXPENDITURE_NOT_FOUND (err u102))
(define-constant ERR_INSUFFICIENT_BUDGET (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_INVALID_STATUS (err u105))
(define-constant ERR_ALREADY_EXISTS (err u106))
(define-constant ERR_INVALID_USER_ROLE (err u107))
(define-constant ERR_PENDING_APPROVAL (err u108))

;; User roles
(define-constant ROLE_ADMIN u1)
(define-constant ROLE_AUDITOR u2)
(define-constant ROLE_VIEWER u3)

;; Budget status constants
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_SUSPENDED u2)
(define-constant STATUS_CLOSED u3)

;; Expenditure status constants
(define-constant EXPENDITURE_PENDING u1)
(define-constant EXPENDITURE_APPROVED u2)
(define-constant EXPENDITURE_REJECTED u3)
(define-constant EXPENDITURE_DISBURSED u4)

;; Data Variables
(define-data-var next-budget-id uint u1)
(define-data-var next-expenditure-id uint u1)
(define-data-var contract-active bool true)
(define-data-var total-budgets-created uint u0)
(define-data-var total-expenditures-recorded uint u0)

;; Data Maps

;; User management
(define-map authorized-users
    principal
    {
        role: uint,
        active: bool,
        created-at: uint,
        created-by: principal
    }
)

;; Budget allocations
(define-map budgets
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        allocated-amount: uint,
        spent-amount: uint,
        status: uint,
        created-by: principal,
        created-at: uint,
        updated-at: uint,
        fiscal-year: uint,
        department: (string-ascii 100)
    }
)

;; Individual expenditures
(define-map expenditures
    uint
    {
        budget-id: uint,
        title: (string-ascii 100),
        description: (string-ascii 500),
        amount: uint,
        recipient: (string-ascii 100),
        category: (string-ascii 50),
        status: uint,
        created-by: principal,
        approved-by: (optional principal),
        created-at: uint,
        approved-at: (optional uint),
        disbursed-at: (optional uint),
        reference-number: (string-ascii 50)
    }
)

;; Budget categories for organization
(define-map budget-categories
    (string-ascii 50)
    {
        active: bool,
        created-at: uint,
        total-allocated: uint,
        total-spent: uint
    }
)

;; Expenditure approvals tracking
(define-map expenditure-approvals
    uint
    {
        required-approvals: uint,
        current-approvals: uint,
        approved-by: (list 5 principal),
        approval-threshold: uint
    }
)

;; Initialize contract owner as admin
(map-set authorized-users CONTRACT_OWNER {
    role: ROLE_ADMIN,
    active: true,
    created-at: stacks-block-height,
    created-by: CONTRACT_OWNER
})

;; Helper Functions

;; Check if user is authorized with specific role
(define-private (is-authorized (user principal) (required-role uint))
    (let ((user-data (map-get? authorized-users user)))
        (match user-data
            user-info (and 
                (get active user-info)
                (<= required-role (get role user-info))
            )
            false
        )
    )
)

;; Check if contract is active
(define-private (is-contract-active)
    (var-get contract-active)
)

;; Generate next budget ID
(define-private (get-next-budget-id)
    (let ((current-id (var-get next-budget-id)))
        (var-set next-budget-id (+ current-id u1))
        current-id
    )
)

;; Generate next expenditure ID
(define-private (get-next-expenditure-id)
    (let ((current-id (var-get next-expenditure-id)))
        (var-set next-expenditure-id (+ current-id u1))
        current-id
    )
)

;; Validate amount is positive
(define-private (is-valid-amount (amount uint))
    (> amount u0)
)

;; Validate status codes
(define-private (is-valid-budget-status (status uint))
    (or (is-eq status STATUS_ACTIVE)
        (or (is-eq status STATUS_SUSPENDED)
            (is-eq status STATUS_CLOSED)))
)

(define-private (is-valid-expenditure-status (status uint))
    (or (is-eq status EXPENDITURE_PENDING)
        (or (is-eq status EXPENDITURE_APPROVED)
            (or (is-eq status EXPENDITURE_REJECTED)
                (is-eq status EXPENDITURE_DISBURSED))))
)

;; Public Functions

;; User Management

;; Add authorized user
(define-public (add-authorized-user (user principal) (role uint))
    (let (
        (caller tx-sender)
    )
        (asserts! (is-contract-active) ERR_UNAUTHORIZED)
        (asserts! (is-authorized caller ROLE_ADMIN) ERR_UNAUTHORIZED)
        (asserts! (or (is-eq role ROLE_ADMIN)
                      (or (is-eq role ROLE_AUDITOR)
                          (is-eq role ROLE_VIEWER))) ERR_INVALID_USER_ROLE)
        (asserts! (is-none (map-get? authorized-users user)) ERR_ALREADY_EXISTS)
        
        (ok (map-set authorized-users user {
            role: role,
            active: true,
            created-at: stacks-block-height,
            created-by: caller
        }))
    )
)

;; Update user role
(define-public (update-user-role (user principal) (new-role uint))
    (let (
        (caller tx-sender)
        (user-data (unwrap! (map-get? authorized-users user) ERR_UNAUTHORIZED))
    )
        (asserts! (is-contract-active) ERR_UNAUTHORIZED)
        (asserts! (is-authorized caller ROLE_ADMIN) ERR_UNAUTHORIZED)
        (asserts! (or (is-eq new-role ROLE_ADMIN)
                      (or (is-eq new-role ROLE_AUDITOR)
                          (is-eq new-role ROLE_VIEWER))) ERR_INVALID_USER_ROLE)
        
        (ok (map-set authorized-users user (merge user-data {
            role: new-role
        })))
    )
)

;; Deactivate user
(define-public (deactivate-user (user principal))
    (let (
        (caller tx-sender)
        (user-data (unwrap! (map-get? authorized-users user) ERR_UNAUTHORIZED))
    )
        (asserts! (is-contract-active) ERR_UNAUTHORIZED)
        (asserts! (is-authorized caller ROLE_ADMIN) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq user CONTRACT_OWNER)) ERR_UNAUTHORIZED)
        
        (ok (map-set authorized-users user (merge user-data {
            active: false
        })))
    )
)

;; Budget Management

;; Create new budget
(define-public (create-budget 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (allocated-amount uint)
    (fiscal-year uint)
    (department (string-ascii 100))
)
    (let (
        (caller tx-sender)
        (budget-id (get-next-budget-id))
        (category-data (default-to {
            active: false,
            created-at: u0,
            total-allocated: u0,
            total-spent: u0
        } (map-get? budget-categories category)))
    )
        (asserts! (is-contract-active) ERR_UNAUTHORIZED)
        (asserts! (is-authorized caller ROLE_ADMIN) ERR_UNAUTHORIZED)
        (asserts! (is-valid-amount allocated-amount) ERR_INVALID_AMOUNT)
        
        ;; Create budget
        (map-set budgets budget-id {
            title: title,
            description: description,
            category: category,
            allocated-amount: allocated-amount,
            spent-amount: u0,
            status: STATUS_ACTIVE,
            created-by: caller,
            created-at: stacks-block-height,
            updated-at: stacks-block-height,
            fiscal-year: fiscal-year,
            department: department
        })
        
        ;; Update category totals
        (map-set budget-categories category {
            active: true,
            created-at: (if (is-eq (get created-at category-data) u0) 
                           stacks-block-height 
                           (get created-at category-data)),
            total-allocated: (+ (get total-allocated category-data) allocated-amount),
            total-spent: (get total-spent category-data)
        })
        
        ;; Update counters
        (var-set total-budgets-created (+ (var-get total-budgets-created) u1))
        
        (ok budget-id)
    )
)

;; Update budget status
(define-public (update-budget-status (budget-id uint) (new-status uint))
    (let (
        (caller tx-sender)
        (budget-data (unwrap! (map-get? budgets budget-id) ERR_BUDGET_NOT_FOUND))
    )
        (asserts! (is-contract-active) ERR_UNAUTHORIZED)
        (asserts! (is-authorized caller ROLE_ADMIN) ERR_UNAUTHORIZED)
        (asserts! (is-valid-budget-status new-status) ERR_INVALID_STATUS)
        
        (ok (map-set budgets budget-id (merge budget-data {
            status: new-status,
            updated-at: stacks-block-height
        })))
    )
)

;; Expenditure Management

;; Record new expenditure
(define-public (record-expenditure
    (budget-id uint)
    (title (string-ascii 100))
    (description (string-ascii 500))
    (amount uint)
    (recipient (string-ascii 100))
    (reference-number (string-ascii 50))
)
    (let (
        (caller tx-sender)
        (expenditure-id (get-next-expenditure-id))
        (budget-data (unwrap! (map-get? budgets budget-id) ERR_BUDGET_NOT_FOUND))
        (available-budget (- (get allocated-amount budget-data) (get spent-amount budget-data)))
    )
        (asserts! (is-contract-active) ERR_UNAUTHORIZED)
        (asserts! (is-authorized caller ROLE_ADMIN) ERR_UNAUTHORIZED)
        (asserts! (is-valid-amount amount) ERR_INVALID_AMOUNT)
        (asserts! (is-eq (get status budget-data) STATUS_ACTIVE) ERR_INVALID_STATUS)
        (asserts! (<= amount available-budget) ERR_INSUFFICIENT_BUDGET)
        
        ;; Create expenditure record
        (map-set expenditures expenditure-id {
            budget-id: budget-id,
            title: title,
            description: description,
            amount: amount,
            recipient: recipient,
            category: (get category budget-data),
            status: EXPENDITURE_PENDING,
            created-by: caller,
            approved-by: none,
            created-at: stacks-block-height,
            approved-at: none,
            disbursed-at: none,
            reference-number: reference-number
        })
        
        ;; Initialize approval tracking
        (map-set expenditure-approvals expenditure-id {
            required-approvals: u1,
            current-approvals: u0,
            approved-by: (list),
            approval-threshold: (if (> amount u1000000) u2 u1)
        })
        
        ;; Update counters
        (var-set total-expenditures-recorded (+ (var-get total-expenditures-recorded) u1))
        
        (ok expenditure-id)
    )
)

;; Approve expenditure
(define-public (approve-expenditure (expenditure-id uint))
    (let (
        (caller tx-sender)
        (expenditure-data (unwrap! (map-get? expenditures expenditure-id) ERR_EXPENDITURE_NOT_FOUND))
        (approval-data (unwrap! (map-get? expenditure-approvals expenditure-id) ERR_EXPENDITURE_NOT_FOUND))
        (budget-data (unwrap! (map-get? budgets (get budget-id expenditure-data)) ERR_BUDGET_NOT_FOUND))
        (new-approval-count (+ (get current-approvals approval-data) u1))
    )
        (asserts! (is-contract-active) ERR_UNAUTHORIZED)
        (asserts! (is-authorized caller ROLE_ADMIN) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status expenditure-data) EXPENDITURE_PENDING) ERR_INVALID_STATUS)
        
        ;; Update approval tracking
        (map-set expenditure-approvals expenditure-id (merge approval-data {
            current-approvals: new-approval-count,
            approved-by: (unwrap! (as-max-len? (append (get approved-by approval-data) caller) u5) ERR_UNAUTHORIZED)
        }))
        
        ;; If enough approvals, update expenditure status
        (if (>= new-approval-count (get approval-threshold approval-data))
            (begin
                ;; Update expenditure to approved
                (map-set expenditures expenditure-id (merge expenditure-data {
                    status: EXPENDITURE_APPROVED,
                    approved-by: (some caller),
                    approved-at: (some stacks-block-height)
                }))
                
                ;; Update budget spent amount
                (map-set budgets (get budget-id expenditure-data) (merge budget-data {
                    spent-amount: (+ (get spent-amount budget-data) (get amount expenditure-data)),
                    updated-at: stacks-block-height
                }))
                
                ;; Update category spent amount
                (let ((category-data (unwrap! (map-get? budget-categories (get category expenditure-data)) ERR_BUDGET_NOT_FOUND)))
                    (map-set budget-categories (get category expenditure-data) (merge category-data {
                        total-spent: (+ (get total-spent category-data) (get amount expenditure-data))
                    }))
                )
                
                (ok "approved-and-allocated")
            )
            (ok "approval-recorded")
        )
    )
)

;; Mark expenditure as disbursed
(define-public (disburse-expenditure (expenditure-id uint))
    (let (
        (caller tx-sender)
        (expenditure-data (unwrap! (map-get? expenditures expenditure-id) ERR_EXPENDITURE_NOT_FOUND))
    )
        (asserts! (is-contract-active) ERR_UNAUTHORIZED)
        (asserts! (is-authorized caller ROLE_ADMIN) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status expenditure-data) EXPENDITURE_APPROVED) ERR_INVALID_STATUS)
        
        (ok (map-set expenditures expenditure-id (merge expenditure-data {
            status: EXPENDITURE_DISBURSED,
            disbursed-at: (some stacks-block-height)
        })))
    )
)

;; Read-only Functions (Query Functions)

;; Get budget information
(define-read-only (get-budget (budget-id uint))
    (map-get? budgets budget-id)
)

;; Get expenditure information
(define-read-only (get-expenditure (expenditure-id uint))
    (map-get? expenditures expenditure-id)
)

;; Get user permissions
(define-read-only (get-user-permissions (user principal))
    (map-get? authorized-users user)
)

;; Get budget category information
(define-read-only (get-category-info (category (string-ascii 50)))
    (map-get? budget-categories category)
)

;; Get total spent amount for a budget
(define-read-only (get-budget-spent (budget-id uint))
    (match (map-get? budgets budget-id)
        budget-data (ok (get spent-amount budget-data))
        (err ERR_BUDGET_NOT_FOUND)
    )
)

;; Get available budget amount
(define-read-only (get-available-budget (budget-id uint))
    (match (map-get? budgets budget-id)
        budget-data (ok (- (get allocated-amount budget-data) (get spent-amount budget-data)))
        (err ERR_BUDGET_NOT_FOUND)
    )
)

;; Get expenditure approval status
(define-read-only (get-expenditure-approvals (expenditure-id uint))
    (map-get? expenditure-approvals expenditure-id)
)

;; Get total budgets created
(define-read-only (get-total-budgets)
    (var-get total-budgets-created)
)

;; Get total expenditures recorded
(define-read-only (get-total-expenditures)
    (var-get total-expenditures-recorded)
)

;; Get contract status
(define-read-only (get-contract-status)
    {
        active: (var-get contract-active),
        total-budgets: (var-get total-budgets-created),
        total-expenditures: (var-get total-expenditures-recorded),
        contract-owner: CONTRACT_OWNER
    }
)

;; Check if user is authorized for specific role
(define-read-only (is-user-authorized (user principal) (role uint))
    (is-authorized user role)
)

;; Administrative Functions

;; Emergency pause contract
(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (var-set contract-active false))
    )
)

;; Resume contract operations
(define-public (resume-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (var-set contract-active true))
    )
)

;; title: budget-tracker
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

