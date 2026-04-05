# Task 5 Workflow Diagram

```mermaid
flowchart LR
    A[Deposit Collateral] --> B[Borrow Debt Token]
    B --> C[Repay Borrowed Amount]
    C --> D[Withdraw Collateral]
    B --> E{Health Factor < 1?}
    E -- Yes --> F[Liquidation]
    E -- No --> C
```
