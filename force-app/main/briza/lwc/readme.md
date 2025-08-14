# Briza Integration Workflow

## Overview
The Briza integration system provides a comprehensive insurance workflow solution that integrates external Briza Air components into Salesforce through a combination of Lightning Web Components (LWC) and Visualforce pages. The system offers two main functionalities:

1. **Dynamic Insurance Questionnaires**: Provides interactive questionnaires for pre-application, application, quote generation and additional coverage and acknowledgment questions.
2. **Credential Management**: Allows insurance agents to manage their commercial carrier credentials for seamless integration with various insurance carriers

## Architecture

```
┌────────────────────────────────────────────────────────────┐
│                    Salesforce Lightning App                │
├────────────────────────────────────────────────────────────┤
│  Policy Record Page → ri_BrizaActionButton                 │
│                           ↓                                │
│                    ┌─────────────┐                         |
|             "Get Quote"       "Manage Credentials"         │
│                    │             │                         │
│                    ↓             ↓                         │
│         ri_BrizaController   ri_BrizaCredentialManager     │
│                    ↓                                       │
│          ┌───────────────────────┐                         │
│          │     Process Type?     │                         │
│          |                       |                         │
|  "Pre-app/app/coverage"       "Quote"                      |
│          |                       |                         │
│          |                       |                         │
│    VF-page/Iframe           Quote Table                    │
|          |                       ↓                         |
|          |             ┌────────────────────────────┐      |
|          |         "Save Quote"           "Answer Coverage |
|          |    (only quotes with premium)     Questions"    |
│          ↓                                          |      │
│  Briza Air Components                               ↓      |
│                                 Back to ri_BrizaController |
|                                  (process Type= Coverage)  |
└────────────────────────────────────────────────────────────┘
```

## Components

### 1. **ri_BrizaActionButton** (LWC)
- **Purpose**: Entry point component with dual action buttons
- **Location**: Policy record page
- **Functionality**: 
  - **"Get Quote" button**: Opens questionnaire modal containing `ri_BrizaController`
  - **"Manage Credentials" button**: Opens credential management modal containing `ri_BrizaCredentialManager`
  - Passes policy ID to both controllers
  - Manages modal states and user interactions

### 2. **ri_BrizaController** (LWC)
- **Purpose**: Main orchestrator component with conditional rendering
- **Responsibilities**:
  - Data fetching from Salesforce APIs
  - Process type determination and routing
  - **ID Management**: Handles both `policyId` (pre-app, application, quote) and `quoteId` (coverage)
  - **Iframe Path**: Renders questionnaire iframe for pre-application, application, and coverage
  - **Quote Table Path**: Renders quote table component for quote process type
  - Iframe communication management
  - Error handling and loading states

### 3. **ri_BrizaCredentialManager** (LWC)
- **Purpose**: Credential management interface
- **Responsibilities**:
  - Carrier credential management
  - Authentication settings for individuals
  - Dynamic Form fields based specific to carriers

### 4. **Briza_Questionnaire.page** (Visualforce)
- **Purpose**: Iframe content for external Briza components˛
- **Features**:
  - Loads Briza Air components from CDN
  - Handles parent-child window communication
  - Manages Workers Compensation data caching
  - Provides utility functions for data handling

## Workflow Process

### Initial Setup
1. **User Action**: User has two options from `ri_BrizaActionButton`:
   - **"Manage Credentials"**: Opens credential management workflow.
   - **"Get Quote"**: Opens questionnaire workflow (Credentials are needed)

#### Credential Management Workflow
1. **Modal Opens**: `ri_BrizaActionButton` opens credential modal
2. **Manager Loads**: `ri_BrizaCredentialManager` initializes (In the backend, creates a brokerageID or gets existing one, specific to an agent, and then proceeds with the credential management).

#### Questionnaire Workflow
1. **Modal Opens**: `ri_BrizaActionButton` opens questionnaire modal
2. **Controller Loads**: `ri_BrizaController` initializes with ID based on context:
   - **Policy ID**: For pre-application, application, and quote processes
   - **Quote ID**: For coverage processes
3. **Data Fetching**: Controller fetches questionnaire data from Salesforce APIs
4. **Process Type Routing**: Controller determines rendering path:
   - **Pre-Application/Application/Coverage**: Renders iframe with Briza questionnaire
   - **Quote**: Renders quote table component for quote management

### Process Types

#### 1. **Pre-Application**
- **Purpose**: Initial business information gathering
- **Required ID**: `policyId`
- **Required Type**: `pre-application`
- **Features**:
  - Business class selection
  - Workers Compensation data loading (only for policyType Worker's Compensation)
  - Hide prefilled questions (this is to disallow editing the information such as PolicyName, policyType-- if need be edit it from Policy/Account from Salesforce)
  - Pre-application answer validation and data transformation (Refer to ri_BrizaUtils)
  - If the available carriers have no appetite, don't support, automatically new pre-application will be created and page will refresh after some seconds.

#### 2. **Application** 
- **Purpose**: Detailed application questionnaire
- **Required ID**: `policyId`
- **Required Type**: `application`
- **Features**: 
  - Don't skip prefilled questions -- allow users to edit information fetched from Salesforce objects
  - If the application process fails due to some missing values, the previously entered answers are prefilled.

#### 4. **Quote**
- **Purpose**: Quote generation and management
- **Required ID**: `policyId`
- **Features**:
  - Quote table display and Quote comparison
  - If a quote is in quoting stage, auto-refetch will trigger every 15 seconds. Manual refetch also possible.
  - Can Requote (Go back to application)
  - Can Restart (Go back to pre-application, start from scratch)
  - Quotes with a premium amount can be saved to Proposed Carriers
  - Additonal coverage questions with acknowledment questions can be answered for more accurate quotes

#### 3. **Coverage**
- **Purpose**: Coverage selection and acknowledgements
- **Required ID**: `quoteId`
- **Features**:
  - Combines both coverage questions and acknowledgment questions
  - If answered correctly, modal closes and quote table is seen with new fine-grained quotes being fetched.


### Communication Protocol

#### Parent → Iframe Messages
```javascript
{
  type: 'pre-application' | 'application' | 'coverage',
  payload: {
    questions: [...],
    layout: [...],
    answers: {...},
    businessClasses: [...], //only for pre-applcaiton
    workersCompConfig: {...} //only for pre-application
  }
}
```

#### Iframe → Parent Messages
```javascript
// Ready state
{ type: 'briza-iframe-ready' }

// Data submission
{ 
  type: 'pre-application' | 'application' | 'coverage',
  answers: {...}
}

// Error handling
{ 
  type: 'error',
  message: 'Error description'
}

// Workers comp ready
{ type: 'workers-comp-ready' }
```


### Common Issues
1. **Iframe not loading**: Check CSP settings, CDN accessibility, permission issues(profile)
2. **Page not visible in Setup**: Permission set assignment needed
3. **Communication failures**: Verify postMessage handlers
4. **Workers comp slow loading**: Large dataset caching in progress (1st time only)

### Debug Tools
- Browser console for iframe logs
- Salesforce debug logs for API issues
- Network tab for CDN loading issues

## Performance Optimization

### Caching Strategy
 - In pre-application process type, For Worker's Compensation policy type, worker's compensation class codes are required.
 - Worker' Compensation class code JSON is 45MB which causes server bottleneck and hits Salesforce governor limits. 


Workers Compensation Data Flow:

```
User Requests Workers Comp Data
         ↓
Check IndexedDB for existing data
         ↓
    ┌─────────┐
    │ Exists? │
    └─────────┘
         ↓
    Yes ─────→ Check if data is stale (>2 hours old)
     │              ↓
     │         ┌─────────┐
     │         │ Stale?  │
     │         └─────────┘
     │              ↓
     │         No ────→ Return cached data (instant load)
     │              ↓
     │         Yes ───→ Clear stale data
     │                   ↓
     └─ No ──────────────┘
                    ↓
         Load JSZip library from CDN
                    ↓
         Fetch compressed ZIP from S3 (~2MB)
                    ↓
         Extract wcClassCodes.json (~45MB)
                    ↓
         Process data by state codes and return data to the iframe
                    ↓
         Store in IndexedDB with timestamp (in the background as even insertion takes time)
                    ↓
         Future requests load instantly from cache
```
- The 2 hr clearing is for if ever the workers compensation class gets changed in the source (S3), cache revalidates after 2 hrs.


### Tracking Parameters

 - Tracking Parameters are implemented, from the LWC part, startQuoteTracking method is invoked, everytime pre-application is created.