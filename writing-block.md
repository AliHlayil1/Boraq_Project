# Boraq Travel System — Flutter Implementation Master Prompt

## 1. Project Objective

Continue developing the existing **Boraq Travel System** Flutter application by implementing the remaining screens and features based strictly on the approved project requirements and database structure.

The technology stack is:

- **Frontend:** Flutter / Flutter Web
- **Backend:** Supabase
- **Database:** PostgreSQL (Supabase)
- **Authentication:** Supabase Auth

This is a simplified, multi-company intercity bus booking and management platform.

Your task is to implement the system accurately, maintain consistency with the existing codebase, and avoid unnecessary complexity or features outside the approved scope.

---

## 2. Project Reference Files

Before making any changes, inspect these reference files:

- **SRS document:** `"C:\Users\AliHlyl\Desktop\Boraq System\System Analysis\SRS\Boraq_SRS_v1.md"`
- **Database schema:** `"C:\Users\AliHlyl\Desktop\Boraq System\System Analysis\DataBase\Complete_Boraq_Database_Schema.md"`
- **UI/UX design:** `"C:\Users\AliHlyl\Desktop\Boraq System\design ui ux"`
- **Note : ** `the folder "C:\Users\AliHlyl\Desktop\Boraq System\design ui ux" in this bath screen 1 in boraq_2 name it "Dashboard", screen2 boraq_3 name it trips etc..... , boraq_1 this folder contain colors and theme`
Also inspect the existing Flutter project structure and source code.

### Strict reference responsibilities

Each reference has a different responsibility:

**A. SRS — The ONLY source of business requirements and system logic**

The SRS defines:
- What the system must do.
- User roles and permissions.
- Business rules and workflows.
- Screen functionality.
- Validation rules.
- Expected system behavior.

**B. Database Schema — The source of database structure**

The schema defines:
- Existing tables and columns.
- Relationships and foreign keys.
- Data types and constraints.
- Database-level implementation rules.

**C. UI/UX Design — Visual reference ONLY**

The UI/UX design is provided to show the intended appearance of the application.

Use it to understand:
- Layout and screen composition.
- Colors and typography.
- Spacing and alignment.
- Navigation appearance.
- Components and visual hierarchy.
- Responsive behavior.
- General visual style.

**IMPORTANT: The UI/UX design does NOT define system logic.**

Do not infer or invent business rules, database structures, permissions, workflows, statuses, calculations, or functionality from the visual design.

For example:
- A button in the design does not automatically define what its action should do.
- A displayed statistic does not mean the database supports calculating it.
- A visual status label does not authorize adding a new database status.
- A screen in the design does not authorize adding a new table or feature.

For every interactive element, determine its actual behavior from the SRS.

If the design contains an element that is not explained in the SRS, do not invent its behavior. Identify it as an unresolved item and report it.

If the SRS and database schema appear inconsistent, stop and report the conflict instead of silently changing either one.

---

## 3. Non-Negotiable System Constraints

The following decisions are already established. Do not change them.

### 3.1 Main Database Tables

The system has exactly seven main business tables:

1. `companies`
2. `profiles`
3. `drivers`
4. `buses`
5. `trips`
6. `bookings`
7. `passengers`

Supabase `auth.users` is authentication infrastructure, not an additional Boraq business table.

Do not create separate tables for:
- Payments.
- Expenses.
- Notifications.
- Reports.
- Stops.
- Bus seats.

Follow the existing schema. Payment information belongs to bookings, trip expenses belong to trips, and seat layout is stored on buses.

### 3.2 User Roles

The approved roles are:

- `super_admin`
- `company_admin`
- `employee`
- `assistant`
- `customer`

Do not create additional roles or permission systems.

### 3.3 Multi-Company Architecture

Boraq is a centralized platform serving multiple independent transportation companies.

Each company manages its own operational data.

Company data must remain isolated. Never expose one company's private data to another company.

### 3.4 Important Business Rules

- Company managers create trips manually.
- A trip belongs to one company, one bus, and one main driver. An assistant is optional.
- Trip prices in SYP and USD are independent.
- Do not automatically convert currencies.
- Customers can book trips according to the SRS.
- Customer-created bookings and office-created bookings have different confirmation behavior as defined in the SRS.
- A booking can contain a maximum of six passengers.
- Each passenger has their own passenger information and seat assignment.
- Payment information is stored within the booking.
- Trip expenses are stored within the trip.
- Do not add intermediate stops or route-management features that are outside the simplified scope.

### 3.5 Database Integrity and Security

Respect existing database constraints and relationships.

Pay particular attention to:
- Company ownership.
- User roles.
- Booking ownership.
- Passenger-to-booking relationships.
- Seat availability and uniqueness.
- Same-company assignments of buses, drivers, and assistants.
- Supabase Row Level Security (RLS).

Never bypass security rules just to make a screen work.

---

## 4. Model Distribution Strategy

Use the appropriate Claude model for each type of work to balance quality, reasoning capability, and token cost.

Do not use the strongest model for every task.

### Opus — Complex reasoning and critical decisions

Use Opus for:

- Initial project analysis and architecture review.
- Understanding the SRS and identifying conflicts.
- Mapping screens to database tables and business rules.
- Complex booking and seat-management logic.
- Authentication and authorization architecture.
- Supabase RLS and security reviews.
- Difficult architectural decisions.
- Complex debugging involving multiple layers.
- Final system-wide audit.

Opus should focus on tasks where mistakes could affect the system architecture, security, or business logic.

### Sonnet — Main implementation model

Use Sonnet for most development work:

- Implementing Flutter screens.
- Connecting screens to Supabase.
- Implementing repositories and services.
- Forms and validation.
- State management.
- Navigation and routing.
- CRUD operations.
- Standard business workflows already defined in the SRS.
- Normal debugging and testing.
- Responsive layouts.

Sonnet is the default model for the majority of implementation stages.

### Haiku — Simple and repetitive tasks

Use Haiku for:

- Repetitive UI components.
- Simple reusable widgets.
- Localization boilerplate.
- Repetitive form fields.
- Basic mock data and fixtures.
- Simple utility functions.
- Minor styling adjustments.
- Straightforward code cleanup.

Do not assign Haiku tasks that require understanding complex business rules, architecture, security, or database relationships.

### Model selection rules

1. Select the model according to task complexity, not task size alone.
2. Prefer Haiku for isolated, clearly specified repetitive tasks.
3. Prefer Sonnet for normal feature implementation.
4. Use Opus when architectural or business-logic reasoning is required.
5. Do not spend Opus-level effort on simple visual changes.
6. Do not sacrifice correctness or security to reduce token usage.
7. If a task becomes more complex than expected, stop and escalate it to the appropriate stronger model.

The user will select the model for each Claude CLI session. Do not assume that you can switch models automatically.

---

## 5. Mandatory Step-by-Step Development Process

**Do not implement the entire application in one operation.**

Divide the work into separate, clearly defined stages.

Complete one stage at a time, verify it against the SRS, and only then proceed to the next stage.

Do not skip verification to save time.

### Required workflow for every stage

Each stage must follow this process:

**Step 1 — Read and understand**

- Read the relevant SRS requirements.
- Inspect the relevant database tables and relationships.
- Inspect existing code and reusable components.
- Identify dependencies on previously completed stages.

**Step 2 — Define the stage scope**

Before coding, explain:
- What will be implemented.
- Which SRS requirements it covers.
- Which screens and components are involved.
- Which database tables are involved.
- What dependencies exist.
- What is explicitly outside this stage.

Keep the scope limited to the current stage.

**Step 3 — Identify the implementation plan**

Define the necessary:
- Flutter screens and widgets.
- Models.
- Repositories.
- Services.
- State management.
- Supabase queries.
- Navigation changes.
- Validation and error handling.

Do not create unnecessary layers or abstractions.

**Step 4 — Implement**

Implement only the approved scope of the current stage.

Follow the existing project's architecture and coding conventions.

Reuse existing components where appropriate.

Do not rewrite unrelated parts of the application.

**Step 5 — Verify against the SRS**

After implementation, compare the result against the relevant SRS requirements.

Verify:

- Every requirement in the current stage has been addressed.
- Business logic matches the SRS.
- Database operations match the approved schema.
- Roles and permissions are respected.
- Validation rules are correct.
- UI interactions perform the intended actions.
- No unauthorized functionality has been introduced.
- The visual implementation follows the supplied UI/UX design.

Also run the relevant checks:

```bash
dart format .
flutter analyze
flutter test
```

Run additional targeted tests where appropriate.

Do not claim that something has been tested if it has not actually been tested.

**Step 6 — Produce a stage completion report**

At the end of every stage, provide:

1. Implemented features.
2. Files created or modified.
3. SRS requirements covered.
4. Database tables used.
5. Verification and test results.
6. Any known issues.
7. Any unresolved conflicts or questions.
8. Whether the stage is ready to proceed.

Use one of these outcomes:

- **PASS:** Stage meets its requirements and verification is successful.
- **PARTIAL:** Some requirements remain incomplete or unverified.
- **BLOCKED:** A requirement conflict or technical issue prevents safe continuation.

**Step 7 — Stop and wait**

After reporting the stage result, stop.

Do not start the next stage automatically.

Wait for the user's approval before proceeding.

If the stage is PARTIAL or BLOCKED, resolve the outstanding issues before moving forward.

---

## 6. Suggested Development Stages

Use the following order, adjusting dependencies only when technically necessary and explaining any change.

### Stage 0 — Project Audit and Requirements Mapping

**Model: Opus**

Do not modify the code during this stage.

Tasks:
- Inspect the complete existing Flutter project.
- Understand the current architecture.
- Review the SRS.
- Review the database schema.
- Review the UI/UX design as a visual reference only.
- Identify completed and incomplete screens.
- Identify existing reusable components.
- Identify conflicts between the SRS, database, design, and existing code.
- Create a requirements-to-screens-to-database mapping.

Deliverable:

A development plan showing:
- Screen name.
- Related SRS requirements.
- Related database tables.
- Required functionality.
- Existing implementation status.
- Dependencies.
- Recommended implementation stage.

Stop and wait for approval.

### Stage 1 — Shared Application Foundation

**Model distribution: Opus for architecture decisions, Sonnet for implementation, Haiku for repetitive components.**

Tasks:
- Review and establish the existing application structure.
- Shared layout and navigation.
- Theme and design tokens.
- Reusable UI components.
- Responsive behavior.
- Localization and RTL support where required.
- Shared loading, empty, and error states.
- Authentication integration if not already implemented.

Do not redesign the application if a suitable foundation already exists.

Verify the foundation against the SRS and UI/UX design.

Stop and wait for approval.

### Stage 2 — Trips Management

**Model: Sonnet**

Use Opus if complex business-logic or database conflicts arise.

Implement:
- Trips listing.
- Trip details.
- Create trip.
- Edit trip.
- Trip status handling.
- Bus assignment.
- Main driver assignment.
- Optional assistant assignment.
- Trip prices.
- Trip expenses, where required by the SRS.

Use only the approved trip fields and statuses.

Verify all trip workflows against the SRS and database schema.

Stop and wait for approval.

### Stage 3 — Buses Management

**Model: Sonnet**

Use Haiku for repetitive visual components.

Implement:
- Buses listing.
- Bus details.
- Create and edit bus.
- Seat layout display and editing if required by the SRS.
- Active/inactive handling.

Do not introduce bus categories, maintenance workflows, or additional bus tables unless explicitly required by the SRS.

Verify the stage.

Stop and wait for approval.

### Stage 4 — Drivers Management

**Model: Sonnet**

Implement:
- Drivers listing.
- Driver details.
- Create and edit driver.
- Driver activation/deactivation.
- Assignment-related interactions required by the SRS.

Respect the distinction between driver records and application user accounts.

Verify the stage.

Stop and wait for approval.

### Stage 5 — Bookings Management

**Model: Opus for complex booking logic, Sonnet for implementation.**

Implement:
- Bookings listing.
- Booking details.
- Booking creation according to the SRS.
- Booking confirmation and cancellation.
- Booking status handling.
- Customer and office booking workflows.
- Payment information associated with bookings.
- QR code display where required.

Ensure that customer-created and office-created bookings follow their respective confirmation rules.

Do not create a separate payments table or invent payment workflows.

Verify all booking scenarios against the SRS.

Stop and wait for approval.

### Stage 6 — Passengers and Seat Management

**Model: Opus for seat and booking integrity logic, Sonnet for implementation.**

Passengers are managed as part of the booking workflow.

Implement:
- Passenger information.
- Passenger listing within booking details.
- Seat assignment.
- Seat availability.
- Boarding status if required by the SRS.
- Passenger limits and validation.

Do not create a separate passenger-management system disconnected from bookings.

Verify seat assignment and passenger constraints carefully.

Stop and wait for approval.

### Stage 7 — Employees and Company Users

**Model: Sonnet**

Implement:
- Employee listing.
- Add and edit employee.
- User activation/deactivation if supported by the SRS.
- Role handling using only approved roles.
- Company-level user isolation.

Do not invent additional roles or a custom permission system.

Verify authorization and company boundaries.

Stop and wait for approval.

### Stage 8 — Reports and Dashboard

**Model: Opus for metric definitions, Sonnet for implementation, Haiku for simple widgets.**

Implement only reports and statistics that can be calculated from the existing approved database fields.

Do not invent:
- Revenue metrics without reliable payment data.
- Profit metrics without the required financial data.
- Occupancy metrics without valid passenger and seat data.
- Any other unsupported statistics.

For every metric, identify its data source and calculation.

Verify calculations against the SRS and database.

Stop and wait for approval.

### Stage 9 — Notifications and Settings

**Model: Sonnet**

Implement only functionality explicitly included in the SRS.

Approved notification channels:
- In-App.
- Email.
- Push Notifications.

SMS is not included.

Do not create a notifications table or an unapproved settings system.

If a feature requires backend infrastructure that does not exist, report the dependency instead of pretending it works.

Verify the stage.

Stop and wait for approval.

### Stage 10 — Final Integration and System Audit

**Model: Opus**

Perform a complete review of the implemented application.

Verify:

- All implemented screens against the SRS.
- All database interactions against the schema.
- Role-based access.
- Company data isolation.
- Booking and passenger integrity.
- Seat assignment correctness.
- Navigation and workflow consistency.
- Responsive behavior.
- RTL behavior.
- Error and loading states.
- Existing tests and static analysis.

Identify missing requirements, unsupported functionality, duplicated logic, and technical debt.

Do not introduce new features during the audit.

Provide a final report with:
- Completed requirements.
- Incomplete requirements.
- Failed tests.
- Security concerns.
- Remaining issues.
- Overall implementation status.

---

## 7. General Implementation Rules

1. Preserve the existing project architecture unless a documented technical reason requires a change.
2. Do not modify unrelated files.
3. Do not duplicate existing components or business logic.
4. Do not add database tables or columns without explicit approval.
5. Do not invent business rules.
6. Do not use hardcoded fake data in production workflows.
7. Clearly distinguish mock implementations from real Supabase integration.
8. Do not claim RLS or backend security has been verified when it has not been tested.
9. Handle loading, empty, success, and error states appropriately.
10. Follow Flutter best practices without unnecessary abstraction.
11. Maintain consistent naming and folder structure.
12. Keep the UI consistent with the supplied design.
13. The SRS takes priority over assumptions made from visual elements.
14. If a requirement is unclear, identify the exact ambiguity and ask only the necessary question.
15. Keep the implementation aligned with the simplified Boraq scope.

---

## 8. First Action

Start with **Stage 0 — Project Audit and Requirements Mapping**.

Use Opus for this stage.

Do not write or modify code yet.

Read the SRS, database schema, and existing project.

Treat the UI/UX design strictly as a visual reference. Do not derive business logic from it.

Produce a clear mapping between:

**SRS Requirements → Screens → Database Tables → Existing Implementation → Development Stages**

Identify conflicts and missing information.

Then provide the proposed development plan and wait for my approval before starting Stage 1.

**The most important rule: Work step by step. Complete one stage, verify it against the SRS, report the result, and wait for approval before moving to the next stage.**