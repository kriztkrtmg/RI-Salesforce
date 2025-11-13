# Document Manager Component - Comprehensive Overview

## Table of Contents

1. [Introduction](#introduction)
2. [The Legacy System](#the-legacy-system)
3. [The New Document Manager](#the-new-document-manager)
4. [Key Features & Improvements](#key-features--improvements)
5. [Technical Architecture](#technical-architecture)
6. [Component Comparison](#component-comparison)
7. [Migration Strategy](#migration-strategy)
8. [Future Enhancements](#future-enhancements)

---

## Introduction

The **Document Manager** (`ri_documentManager`) is a comprehensive document management solution built to streamline document tracking, requesting, uploading, and status management across Policies, Accounts, and Underwriting Submissions in the Veruna Salesforce org.

This document explains what we built, the problems it solves, and how it compares to existing components.

---

## The Legacy System

### Existing Components

Before the Document Manager, document handling was fragmented across multiple components:

#### 1. **`ri_documentUploader`** (Activity-based Upload)

- **Location**: `force-app/main/activities/lwc/ri_documentUploader/`
- **Purpose**: Simple file upload to VDocs
- **Features**:
  - Upload files to VDocs with document type selection
  - Add notes to uploaded documents
  - Support for Error & Omission toggle
  - Share with Agent toggle (for Underwriting)
  - Creates Activity/Events on related records
- **Limitations**:
  - **No centralized tracking**: Documents uploaded here aren't tracked in a unified system
  - **No status management**: No way to track if documents are pending, requested, or completed
  - **No requirement enforcement**: Can't define which documents are required
  - **No customer-facing distinction**: Can't request documents from customers
  - **No e-sign integration**: Can't trigger e-sign workflows
  - **Inconsistent labeling**: Uses document type codes instead of user-friendly labels

#### 2. **`ri_DocumentUploadPage`** (Upload Component/Page)

- **Location**: `force-app/main/default/lwc/ri_DocumentUploadPage/`
- **Purpose**: LWC component for document uploads (embeddable or standalone page)
- **Features**:
  - Upload files to VDocs
  - Document type selection
  - Custom document type naming for "Other" documents
  - Files available in VDocs after upload
- **Limitations**:
  - **No centralized tracking**: Documents not tracked in Document_Item__c
  - **No status management**: Can't track document lifecycle (pending → requested → uploaded)
  - **No requirement enforcement**: Can't define required documents
  - **No customer request workflow**: Can't request documents from customers
  - **No e-sign integration**: Can't trigger e-sign workflows

#### 3. **`RI_DocumentRequestService`** (Legacy Request System)

- **Location**: `force-app/main/documentRequest/classes/`
- **Purpose**: Request documents via external API/email
- **Features**:
  - Build document request payloads
  - Send document requests via queueable jobs
  - Email-based document requests
- **Limitations**:
  - **Separate from upload tracking**: No integration with uploaded documents
  - **No unified view**: Can't see requested vs uploaded documents together
  - **Complex architecture**: Multiple services, payload builders, queueables
  - **No real-time status**: Status updates aren't reflected immediately
  - **No mapper integration**: Doesn't leverage Document_Mapper__c for requirements

#### 4. **Document_Mapper__c without Document_Item__c**

- The `Document_Mapper__c` object existed to define document requirements but had no tracking mechanism
- Documents were requested/uploaded but not tracked against mappers
- No way to see completion status of mapped documents

### Key Problems with the Legacy System


| Problem                        | Impact                                                                                                                          |
| -------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| **Fragmented Tracking**        | Documents uploaded, requested, and completed were tracked in different places (Activities, VDocs, emails)                       |
| **No Unified Status**          | Agents couldn't see a single view of all document statuses                                                                      |
| **Manual Follow-ups**          | No systematic way to track pending requests or send reminders                                                                   |
| **No Requirement Enforcement** | Couldn't enforce required documents before policy binding                                                                       |
| **Inconsistent Labeling**      | Documents referred to by codes (ACORD125) instead of user-friendly names (ACORD 125 - Commercial General Liability Application) |
| **E-Sign Disconnected**        | E-sign requests weren't tracked alongside other documents                                                                       |
| **Search/Filter Missing**      | No way to search through documents by name, type, or status                                                                     |
| **No Re-request Logic**        | Once a document was marked as complete, couldn't re-request if needed                                                           |

---

## The New Document Manager

### What We Built

The **`ri_documentManager`** component is a complete rewrite that unifies document tracking, requesting, uploading, and status management into a single, cohesive system.

### Core Concept: Document Item Tracking

The component introduces **`Document_Item__c`** as the single source of truth for all document lifecycle events.

```
Document_Mapper__c (Template)  →  Document_Item__c (Instance)  →  VDocs/E-Sign (File)
      ↓                                    ↓                              ↓
  "What we need"              "Status of what we need"           "The actual file"
```

### Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                      ri_documentManager (LWC)                   │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  - Unified document table with search/filter              │  │
│  │  - Request, Upload, Delete, Cancel, E-Sign actions        │  │
│  │  - Real-time status tracking                              │  │
│  │  - Bulk request documents                                 │  │
│  └───────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│              RI_DocumentItemController (Apex)                   │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  - @AuraEnabled methods for LWC                           │  │
│  │  - Thin controller layer                                  │  │
│  └───────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│              RI_DocumentItemService (Apex)                      │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  - Core business logic                                    │  │
│  │  - CRUD operations on Document_Item__c                    │  │
│  │  - Status management (Pending → Requested → Uploaded)     │  │
│  │  - Integration with VDocs, E-Sign, Parent Records         │  │
│  └───────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────────┐
│                    Document_Item__c (Object)                    │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │  - Tracks individual document lifecycle                   │  │
│  │  - Links to Document_Mapper__c (template)                 │  │
│  │  - Polymorphic parent (Policy/Account/Submission)         │  │
│  │  - Status: Pending → Requested → Uploaded/Cancelled       │  │
│  └───────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

---

## Key Features & Improvements

### 1. **Unified Document View**

- **Single Table**: All documents (from mappers + manually uploaded) in one place
- **Real-time Status**: See which documents are pending, requested, uploaded, or completed
- **Search & Filter**: Powerful search across document name, type, label, and status
- **Visual Indicators**: Color-coded status badges, progress tracking

### 2. **Intelligent Document Management**

#### Document Lifecycle States

```
┌─────────┐     Request     ┌───────────┐     Upload     ┌──────────┐
│ Pending │  ────────────>  │ Requested │  ────────────> │ Uploaded │
└─────────┘                 └───────────┘                └──────────┘
     │                            │                            │
     │                            │                            │
     └────> Upload ──────────────┴───────────────────────────>│
                                  │                            │
                              Cancel                        Delete
                                  ↓                            ↓
                            ┌───────────┐               ┌─────────┐
                            │ Cancelled │               │ Deleted │
                            └───────────┘               └─────────┘
```

#### Semantic Status Handling

- **Pending**: Document requirement exists but no action taken
- **Requested**: Document request sent to customer
- **E-Sign Requested**: E-signature request sent to customer
- **Uploaded**: Document uploaded (either by agent or customer)
- **E-Sign Completed**: Document signed via e-sign workflow
- **Cancelled**: Request was rescinded (can re-request)
- **Deleted**: Uploaded file was removed (can re-upload)
- **Declined**: Customer declined to provide document

### 3. **Smart Checkbox Logic**

- Show checkboxes only for **customer-facing** documents
- Hide checkboxes for documents already **Requested** or **E-Sign Requested** (avoid duplicate requests)
- Allow re-requesting cancelled or completed documents (flexible workflow)

### 4. **Mapper-Based + Manual Uploads**

- **Mapper-based documents**: Defined in `Document_Mapper__c`, automatically displayed
- **Manual uploads**: Upload any document not in mappers (quotes, proposals, misc files)
- **Unified tracking**: Both types tracked in `Document_Item__c`

### 5. **Enhanced UX**

#### Before

```
┌────────────────────────────────────────────┐
│  Document Name 1          [Upload] [Request] │
│  Document Name 2          [Upload] [Request] │
│  Document Name 3          [Upload] [Request] │
│  ...                                         │
│  [Upload Additional Documents]              │ ← Inside table
└────────────────────────────────────────────┘
```

#### After

```
┌────────────────────────────────────────────┐
│  🔍 Search documents...           ↻ Refresh │
├────────────────────────────────────────────┤
│  ┌──────────────────────────────────────┐  │
│  │ Document Name 1  ✓ Uploaded          │  │ ← Scrollable
│  │ Document Name 2  ⏳ Requested         │  │
│  │ Document Name 3  ⚠️ Pending           │  │
│  │ ...                                  │  │
│  └──────────────────────────────────────┘  │
├────────────────────────────────────────────┤
│  [Request Selected] [Upload Additional]    │ ← Outside, always visible
└────────────────────────────────────────────┘
```

#### Improvements

- **Search bar**: Filter documents by name, type, label, or status
- **Scrollable table**: Fixed height with sticky header
- **Action buttons outside table**: Always accessible, not buried
- **Inline refresh**: Refresh button keeps data current without forcing a full page reload
- **Pill-styled buttons**: Modern, compact, inverted color theme
- **Confirmation modals**: For destructive actions (delete, cancel)
- **Preview vs download clarity**: Previewable documents surface a `Preview` pill, while others expose a dedicated `Download` pill that reuses the legacy download helper
- **Responsive design**: Works on all screen sizes

### 6. **Confirmation Dialogues**

- **Delete confirmation**: "Are you sure you want to delete this document?"
- **Cancel request confirmation**: "Are you sure you want to cancel the request?"
- **Clear messaging**: Explains consequences of each action

### 7. **Filename as Label for Manual Uploads**

- Manual uploads use the **filename** as `Agent_Document_Label__c`
- Agents recall files by their names, not generic codes
- Document type is the **selected type** from dropdown (INFOREQ, OTH, etc.)
- **Notes support**: Any notes added during upload are saved to the `Notes__c` field on Document_Item__c

### 8. **Layered Apex Architecture**

#### Service Layer (`RI_DocumentItemService`)

- Pure business logic
- No `@AuraEnabled` annotations
- Reusable across different contexts (LWC, webhooks, batch jobs)
- Single responsibility: Manage `Document_Item__c` lifecycle

#### Controller Layer (`RI_DocumentItemController`)

- Thin wrapper with `@AuraEnabled` methods
- Exposes service methods to LWC
- Handles LWC-specific concerns (parameter marshalling, exception handling)

#### Benefits

- **Separation of concerns**: Business logic separate from LWC interface
- **Reusability**: Service methods can be called from webhooks, flows, batch jobs
- **Testability**: Easier to unit test service layer
- **Maintainability**: Changes to business logic don't affect LWC interface

### 9. **VDocs & E-Sign Integration**

- **VDocs**: Upload/delete documents via `RI_VDocAPIService`
- **DocuSeal E-Sign**: Request, track, and recall e-signatures
- **Webhook support**: Real-time status updates from DocuSeal webhooks
  - **Sent** → Status changes to "E-Sign Requested"
  - **Opened** → Customer opened the e-sign request (status tracked)
  - **Started** → Customer started filling out the form (status tracked)
  - **Completed** → Document signed, status changes to "E-Sign Completed"
  - **Declined/Cancelled** → Customer declined or cancelled the request
- **Real-time tracking**: See exactly where customers are in the e-sign process

### 10. **Parent Record Updates** 🔥

**This is a major feature that enables direct field tracking on parent records without querying Document_Item__c!**

- **Automatic field updates**: When a document is completed (uploaded or e-signed), automatically update a field on the parent record
- **Example**: Mark `ACORD_125_Received__c = 'Yes'` on Policy when ACORD 125 is uploaded
- **Benefits**:
  - **No queries needed**: Check document status directly on Policy/Account/Submission
  - **Formula fields**: Use these fields in formulas, validation rules, flows
  - **List views**: Filter policies by document completion status
  - **Reporting**: Build reports on document completion without joining Document_Item__c
- **Configuration**: Set `Parent_Field_API_Name__c` on `Document_Mapper__c` to specify which field to update
- **Flexible**: Each document type can update a different field
- **Supported statuses**: Triggers on "Uploaded" and "E-Sign Completed"

### 11. **Reason-Driven Status History**

- **Contextual tracking**: Cancellations, deletions, and manual uploads can capture an agent-supplied reason that is timestamped and appended to the document notes.
- **Multi-source resolution**: `updateDocumentStatusWithReason` can now find the matching `Document_Item__c` by `Id`, `VDocs_Document_ID__c`, or `ESign_Submission_ID__c`, keeping legacy flows and new components aligned.
- **Smart note formatting**: Duplicate “initial” notes are automatically suppressed so users only see the consolidated, chronological “Status Update” entry.

---

## Technical Architecture

### Custom Objects

#### **Document_Mapper__c** (Template)

Defines **what** documents are needed for different scenarios.


| Field                        | Purpose                                                                           |
| ------------------------------ | ----------------------------------------------------------------------------------- |
| `Document_Label__c`          | User-friendly name (e.g., "ACORD 125 - Commercial General Liability Application") |
| `VDocs_GenCode__c`           | VDocs document type code (e.g., "ACORD125")                                       |
| `Agent_Document_Label__c`    | Label shown to agents                                                             |
| `Customer_Document_Label__c` | Label shown to customers                                                          |
| `Customer_Facing__c`         | Whether document should be requested from customers                               |
| `Esign_Requested__c`         | Whether document requires e-signature                                             |
| `Is_Required__c`             | Whether document is mandatory                                                     |
| `Department__c`              | Filter by policy department (Personal, Commercial, etc.)                          |
| `Policy_Type__c`             | Filter by policy type (Auto, Home, GL, etc.)                                      |
| `Parent_Field_API_Name__c`   | Field to update on parent when document is completed                              |

#### **Document_Item__c** (Instance)

Tracks the **lifecycle** of individual document requirements.


| Field                        | Purpose                                                                       |
| ------------------------------ | ------------------------------------------------------------------------------- |
| `Parent_Record_Id__c`        | Polymorphic parent (Policy, Account, Submission ID)                           |
| `Parent_Object_Type__c`      | Parent type ('Policy', 'Account', 'Submission')                               |
| `Document_Type__c`           | Document name from mapper                                                     |
| `VDocs_GenCode__c`           | VDocs document type                                                           |
| `Status__c`                  | Current status (Pending, Requested, Uploaded, etc.)                           |
| `Agent_Document_Label__c`    | Label for agents (filename for manual uploads)                                |
| `Customer_Document_Label__c` | Label for customers                                                           |
| `VDocs_Document_ID__c`       | Link to VDocs document                                                        |
| `Uploaded_File_Name__c`      | Original filename                                                             |
| `ESign_Submission_ID__c`     | DocuSeal submission ID                                                        |
| `Is_Required__c`             | Whether this document is required                                             |
| `Is_Internal__c`             | Whether document is internal-only                                             |
| `Needs_ESign__c`             | Whether document needs e-signature                                            |
| `Notes__c`                   | Additional notes about the document                                           |
| `Source__c`                  | How the document was created (Agent - Manual, Customer Request, E-Sign, etc.) |
| `Request_Date__c`            | When document was requested                                                   |
| `Upload_Date__c`             | When document was uploaded                                                    |
| `Completed_Date__c`          | When document was completed (uploaded or e-signed)                            |
| `Cancelled_Date__c`          | When request was cancelled                                                    |

### Apex Classes

#### **RI_DocumentItemService** (Service Layer)

```apex
// Core service methods (no @AuraEnabled)
public static List<Document_Item__c> createDocumentItems(...)
public static Document_Item__c markAsUploaded(...)
public static void markAsRequested(Id itemId)
public static void markAsCancelled(Id itemId)
public static void markAsESignRequested(...)
public static void updateFromESignWebhook(...) // Called by webhooks
public static Document_Item__c updateDocumentStatus(...)
public static List<Document_Item__c> getDocumentItems(...)
```

- **Reason-aware updates**: `updateDocumentStatusWithReason(...)` centralizes all status transitions (upload, delete, cancel, e-sign) and supports lookups via `Id`, `VDocs_Document_ID__c`, or `ESign_Submission_ID__c`.
- **Note helper**: Dedicated logic formats and appends timestamped notes, preventing duplication while preserving the latest reason supplied by agents.

#### **RI_DocumentItemController** (LWC Controller)

```apex
// Thin controller wrapping service methods
@AuraEnabled
public static List<Document_Item__c> createDocumentItems(...) {
    return RI_DocumentItemService.createDocumentItems(...);
}

@AuraEnabled
public static void markAsRequested(Id itemId) {
    RI_DocumentItemService.markAsRequested(itemId);
}
// ... etc
```

#### **RI_DocumentItemController_TEST** (Test Class)

- Comprehensive test coverage for controller and service layers
- Uses `System.runAs` for proper user context testing
- Tests all status transitions

### LWC Component Structure

#### **ri_documentManager.js** (Main Logic)

- **Wire Services**: `getDocumentMapperForCustomer`, `getDocumentItems`, `getRecord` (for Policy fields)
- **Computed Properties**:
  - `allDocumentTypes`: Merges mappers with document items
  - `filteredDocumentTypes`: Applies search filter
  - `completedDocumentsCount`, `totalDocumentsCount`: Progress tracking
- **Event Handlers**:
  - `handleFileChange`: Agent uploads directly from table
  - `handleRequestDocument`: Request individual document
  - `handleRequestSelectedDocuments`: Bulk request
  - `handleDeleteDocument`: Delete uploaded file or cancel request
  - `handleCancelRequest`: Cancel document request (with confirmation)
  - `handlePreviewDocument`: Preview document in new tab
  - `handleUploadSuccess`: Track manually uploaded documents
  - `handleSearchChange`: Filter documents
  - `handleDocumentSelection`: Checkbox selection

#### **ri_documentManager.html** (Template)

- Search input at the top
- Scrollable table with sticky header
- Action buttons outside table
- Confirmation modals for destructive actions
- Uploader modal for additional documents

#### **ri_documentManager.css** (Styling)

- Modern, clean design
- Color-coded status badges
- Responsive layout
- Pill-styled buttons with hover effects
- Compact modal design

---

## Component Comparison

### Feature Matrix


| Feature                   | `ri_documentUploader` | `ri_DocumentUploadPage` | Legacy Request System | **`ri_documentManager`** |
| --------------------------- | ----------------------- | ------------------------- | ----------------------- | -------------------------- |
| **Upload to VDocs**       | ✅                    | ✅                      | ❌                    | ✅                       |
| **Track Upload Status**   | ❌ (Activity only)    | ❌                      | ❌                    | ✅ (Document_Item__c)    |
| **Request Documents**     | ❌                    | ❌                      | ✅ (Email only)       | ✅ (Tracked)             |
| **E-Sign Integration**    | ❌                    | ❌                      | ❌                    | ✅                       |
| **Unified View**          | ❌                    | ❌                      | ❌                    | ✅                       |
| **Status Management**     | ❌                    | ❌                      | ⚠️ (External)       | ✅                       |
| **Mapper Integration**    | ❌                    | ❌                      | ❌                    | ✅                       |
| **Required Documents**    | ❌                    | ❌                      | ❌                    | ✅                       |
| **Bulk Request**          | ❌                    | ❌                      | ⚠️ (Complex)        | ✅                       |
| **Search/Filter**         | ❌                    | ❌                      | ❌                    | ✅                       |
| **Re-request Logic**      | ❌                    | ❌                      | ❌                    | ✅                       |
| **Delete/Cancel**         | ❌                    | ❌                      | ❌                    | ✅                       |
| **User-Friendly Labels**  | ❌                    | ❌                      | ❌                    | ✅                       |
| **Manual Uploads**        | ✅                    | ✅                      | ❌                    | ✅                       |
| **Document Notes**        | ✅                    | ❌                      | ❌                    | ✅ (View only)           |
| **Parent Record Update**  | ❌                    | ❌                      | ❌                    | ✅                       |
| **Embedded in Flexipage** | ✅                    | ✅                      | ❌                    | ✅                       |

### Use Case Comparison

#### Scenario: Agent needs to request ACORD 125 from customer

**With `ri_documentUploader`**:

1. Agent can't request, only upload
2. Agent manually emails customer or uses external system
3. No tracking of request

**With Legacy Request System**:

1. Agent uses separate component/flow to trigger request
2. Email sent via queueable
3. No way to see if document was uploaded later

**With `ri_documentManager`**:

1. Agent checks checkbox next to "ACORD 125"
2. Clicks "Request Selected Documents"
3. Status changes to "Requested" in UI
4. When customer uploads, status automatically updates to "Uploaded"

#### Scenario: Agent uploads a quote manually

**With `ri_documentUploader`**:

1. Agent uploads file, selects "OTH" (Other) type
2. File uploaded to VDocs
3. Activity created on record
4. No way to see this document alongside other documents

**With `ri_documentManager`**:

1. Agent clicks "Upload Additional Documents"
2. Selects document type (QUOTE, INFOREQ, OTH, etc.)
3. Uploads file
4. Document appears in unified table with filename as label
5. Status shows "Uploaded"
6. Can delete/re-upload if needed

#### Scenario: Customer needs to e-sign ACORD 125

**With Legacy System**:

1. Agent uses separate e-sign component
2. E-sign request sent
3. No visibility of e-sign status in document view

**With `ri_documentManager`**:

1. Agent clicks "E-Sign" button next to "ACORD 125"
2. DocuSeal submission created
3. Status shows "E-Sign Requested"
4. When customer signs, webhook updates status to "E-Sign Completed"
5. Parent record field updated (e.g., `ACORD_125_Received__c = Yes`)

---

## Migration Strategy

### Can We Replace Old Components?

**Short Answer**: **Yes, but selectively.**

### Recommended Approach

#### 1. **Replace `ri_documentUploader` in specific contexts**

**Where to keep `ri_documentUploader`**:

- **Activities tab**: For quick, ad-hoc document uploads without lifecycle tracking
- **Underwriting submissions**: Where complex notes and error & omission toggles are needed
- **Places where agents just need to "attach a file"**: No requirement tracking needed

**Where to replace with `ri_documentManager`**:

- **Policy record pages**: For structured document requirements (ACORD forms, etc.)
- **New Business workflows**: Where specific documents are required before binding
- **Service/Claims**: Where document requests and tracking are critical

#### 2. **Replace `ri_DocumentUploadPage`**

**Migration**: ✅ **Safe to replace in most cases**

- Basic upload functionality with no lifecycle tracking
- `ri_documentManager` provides all features + document tracking
- Files uploaded via both components go to VDocs
- **Key difference**: `ri_documentManager` tracks uploads in Document_Item__c for unified visibility
- Update embedded instances and navigation/quick actions to point to `ri_documentManager`

#### 3. **Deprecate Legacy Request System** (Gradually)

**Migration Plan**:

1. **Phase 1**: Use `ri_documentManager` for new document requests
2. **Phase 2**: Backfill existing requested documents into `Document_Item__c`
3. **Phase 3**: Redirect all document request flows to `ri_documentManager`
4. **Phase 4**: Deprecate `RI_DocumentRequestService` and related classes

**Keep in mind**:

- Legacy system may have integrations with external systems
- Email templates may reference old payloads
- Migration needs data backfill script

#### 4. **Mapper Management**

**Action Required**:

- Populate `Document_Mapper__c` with all document types used across the org
- Ensure mappers have user-friendly labels (`Document_Label__c`, `Agent_Document_Label__c`)
- Set up mappers for different departments and policy types

### Migration Checklist

- [ ] Audit existing document upload touchpoints in org
- [ ] Identify where `ri_documentUploader` is used (Activities, UW, etc.)
- [ ] Determine which can be replaced with `ri_documentManager`
- [ ] Create `Document_Mapper__c` records for all required documents
- [ ] Update Flexipages to include `ri_documentManager`
- [ ] Train users on new component
- [ ] Backfill historical document requests into `Document_Item__c`
- [ ] Redirect document request flows to new system
- [ ] Monitor adoption and usage
- [ ] Deprecate old components after stabilization period

---

## Future Enhancements

### Planned Features

1. **Bulk Actions**

   - Delete multiple documents at once
   - Cancel multiple requests at once
2. **Email Notifications**

   - Auto-send email when document is requested
   - Send reminders for pending requests
   - Notify agents when customer uploads document
3. **Document Expiration**

   - Track document expiration dates (e.g., insurance certificates)
   - Alert agents when documents are about to expire
4. **Version Control**

   - Track multiple versions of the same document
   - Show version history
5. **Customer Portal Integration**

   - Allow customers to upload documents directly via portal
   - Real-time status updates visible to customers
6. **Analytics Dashboard**

   - Document completion rates by policy type
   - Average time to complete document requests
   - Most frequently requested documents
7. **AI-Powered Document Classification**

   - Auto-detect document type from uploaded file
   - Extract metadata from documents (policy numbers, dates, etc.)
8. **Template-Based E-Sign**

   - Pre-fill e-sign documents with data from Salesforce
   - Map form fields to Salesforce fields
9. **Audit Trail**

   - Track all status changes with timestamps
   - Show who requested, uploaded, cancelled, deleted
10. **Mobile Optimization**

    - Responsive design for mobile devices
    - Allow agents to upload documents from mobile

---

## Conclusion

The **`ri_documentManager`** component represents a significant evolution in document management within the Veruna Salesforce org. By unifying document tracking, requesting, uploading, and status management into a single component backed by a robust data model (`Document_Item__c`), we've solved major pain points that existed in the legacy system.

### Key Wins

✅ **Single Source of Truth**: `Document_Item__c` tracks entire document lifecycle
✅ **Unified View**: All documents (mapper-based + manual) in one table
✅ **Real-time Status**: See pending, requested, uploaded, completed states
✅ **Flexible Workflow**: Request, cancel, re-request, upload, delete
✅ **E-Sign Integration**: Track e-sign requests alongside uploads
✅ **Search & Filter**: Powerful search across all document attributes
✅ **Modern UX**: Clean, responsive, user-friendly interface
✅ **Layered Architecture**: Reusable service layer, thin controller
✅ **Extensible**: Easy to add new features (email notifications, analytics, etc.)

### Next Steps

1. **Rollout to production** with careful change management
2. **Train users** on the new component
3. **Monitor adoption** and gather feedback
4. **Iterate** based on user feedback
5. **Gradually deprecate** legacy components as adoption grows

---

**Document Version**: 1.0
**Last Updated**: November 12, 2025
**Author**: Arijeet Chakravarty
**Component Location**: `force-app/main/documentItemRequest/`
