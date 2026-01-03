# Sharing Framework - Technical Implementation Documentation

## Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Design Patterns](#design-patterns)
4. [Core Components](#core-components)
5. [Sharing Strategies](#sharing-strategies)
6. [Batch Processing](#batch-processing)
7. [Integration Points](#integration-points)
8. [Error Handling & Logging](#error-handling--logging)
9. [Performance Considerations](#performance-considerations)
10. [Testing Strategy](#testing-strategy)
11. [Deployment Guide](#deployment-guide)
12. [Maintenance & Extensibility](#maintenance--extensibility)

---

## Overview

The Sharing Framework is an object-oriented, enterprise-grade solution for managing record sharing with Agency Members in Salesforce. It replaces legacy sharing code with a maintainable, extensible, and testable architecture that follows industry-standard OOP principles and design patterns.

### Key Features

- **Object-Oriented Design**: Utilizes interfaces, abstract classes, and inheritance
- **DRY Principles**: Eliminates code duplication across different object types
- **Strategy Pattern**: Supports different sharing behaviors for Retail vs. Platform/Hive agencies
- **Factory Pattern**: Centralized creation of share builders and strategies
- **Template Method Pattern**: Standardized batch processing workflow
- **Comprehensive Error Handling**: Robust logging and error management
- **Performance Optimized**: Bulk operations and efficient data structures

### Supported Objects

- Account
- Policy (VRNA__Policy__c)
- Inbound Lead Form (Inbound_Lead_Form__c)
- Partner (Partner__c)

---

## Architecture

### High-Level Architecture

```text
┌─────────────────────────────────────────────────────────────┐
│                    Trigger Handlers                         │
│  (AfterInsert/AfterUpdate triggers on supported objects)    │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│                  RI_SharingHelper                           │
│  (Static helper methods for trigger integration)            │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│                  RI_SharingService                          │
│  (Orchestrates sharing operations)                          │
└──────────┬───────────────────────────────┬──────────────────┘
           │                               │
           ▼                               ▼
┌──────────────────────┐      ┌──────────────────────────┐
│  RI_SharingFactory   │      │   RI_SharingContext      │
│  (Creates builders   │      │   (Holds sharing data)   │
│   and strategies)    │      │                          │
└──────────┬───────────┘      └──────────────────────────┘
           │
           ├───────────────────┬──────────────────┐
           ▼                   ▼                  ▼
┌──────────────────┐  ┌───────────────────┐  ┌──────────────┐
│ Share Builders   │  │ Sharing Strategies│  │ RI_Sharing   │
│ (Build share     │  │ (Determine who    │  │ Utility      │
│  records)        │  │  to share with)   │  │ (Data access)│
└──────────────────┘  └───────────────────┘  └──────────────┘
           │                   │
           └──────────┬────────┘
                      ▼
           ┌──────────────────┐
           │ RI_ShareRecord   │
           │ Inserter         │
           │ (DML operations) │
           └──────────────────┘
```

### Class Hierarchy

#### Interfaces

- `RI_IShareBuilder`: Contract for building share records
- `RI_ISharingStrategy`: Contract for determining sharing logic

#### Abstract Classes

- `RI_AbstractShareBuilder`: Base class for all share builders
- `RI_AbstractSharingBatch`: Base class for all batch sharing operations

#### Concrete Implementations

- **Share Builders**: `RI_AccountShareBuilder`, `RI_PolicyShareBuilder`, `RI_IBLFShareBuilder`, `RI_PartnerShareBuilder`
- **Sharing Strategies**: `RI_RetailOrFranchiseSharingStrategy`, `RI_PlatformOrHiveSharingStrategy`
- **Batch Classes**: `RI_AccountSharingBatch`, `RI_PolicySharingBatch`, `RI_IBLFSharingBatch`, `RI_PartnerSharingBatch`

---

## Design Patterns

### 1. Strategy Pattern

**Purpose**: Encapsulate different sharing algorithms for Retail vs. Platform/Hive agencies

**Implementation**:

- `RI_ISharingStrategy` interface defines the contract
- `RI_RetailOrFranchiseSharingStrategy`: Shares with all active agency members (except sub-producers)
- `RI_PlatformOrHiveSharingStrategy`: Shares with agency managers and producers of sub-producers

**Usage**:

```apex
RI_ISharingStrategy strategy = RI_SharingFactory.createSharingStrategy(
    agencyType, agencyName, branchValue
);
List<SObject> shares = strategy.generateShares(context, shareBuilder);
```

### 2. Factory Pattern

**Purpose**: Centralize object creation logic

**Implementation**:

- `RI_SharingFactory` creates share builders and strategies based on object type and agency type
- Eliminates conditional logic scattered throughout the codebase

**Usage**:

```apex
RI_IShareBuilder builder = RI_SharingFactory.createShareBuilder('Account');
RI_ISharingStrategy strategy = RI_SharingFactory.createSharingStrategy(
    'Retail', 'Agency Name', 'Branch Value'
);
```

### 3. Builder Pattern

**Purpose**: Construct share records with consistent structure

**Implementation**:

- `RI_IShareBuilder` interface defines the build contract
- Each concrete builder (`RI_AccountShareBuilder`, etc.) implements object-specific share record construction

**Usage**:

```apex
RI_IShareBuilder builder = new RI_AccountShareBuilder();
SObject share = builder.buildShare(recordId, userId, 'Edit');
```

### 4. Template Method Pattern

**Purpose**: Define the skeleton of batch processing algorithm

**Implementation**:

- `RI_AbstractSharingBatch` defines the batch workflow (start, execute, finish)
- Subclasses implement specific methods: `buildQueryLocator()`, `generateShares()`, `createShareBuilder()`

**Usage**:

```apex
public class RI_AccountSharingBatch extends RI_AbstractSharingBatch {
    protected override Database.QueryLocator buildQueryLocator() {
        // Account-specific query
    }
    
    protected override List<SObject> generateShares(List<SObject> scope) {
        // Account-specific share generation
    }
}
```

---

## Core Components

### RI_SharingService

**Purpose**: Main orchestration class for sharing operations

**Key Methods**:

- `shareRecordsWithAgencyMembers(List<SObject> records)`: Entry point for sharing operations

**Responsibilities**:

- Builds sharing context
- Retrieves appropriate share builder and strategy
- Generates shares for all records
- Inserts shares via `RI_ShareRecordInserter`

**Flow**:

1. Validates input records
2. Builds `RI_SharingContext` with all necessary data
3. Gets share builder from factory
4. Generates shares for each record using appropriate strategy
5. Inserts shares with error handling

### RI_SharingHelper

**Purpose**: Static helper methods for trigger integration

**Key Methods**:

- `shareAccountsWithAgencyMembers(List<Account> accounts)`
- `sharePoliciesWithAgencyMembers(List<VRNA__Policy__c> policies)`
- `sharePolicyRecordWithAccountOwner(List<VRNA__Policy__c> policies)`
- `shareIBLFWithAgencyMembers(List<Inbound_Lead_Form__c> iblfs)`
- `sharePartnersWithAgencyMembers(List<Partner__c> partners)`

**Usage in Triggers**:

```apex
trigger AccountTrigger on Account (after insert, after update) {
    if (Trigger.isAfter && (Trigger.isInsert || Trigger.isUpdate)) {
        RI_SharingHelper.shareAccountsWithAgencyMembers(Trigger.new);
    }
}
```

### RI_SharingContext

**Purpose**: Data transfer object holding all information needed for sharing operations

**Properties**:

- `records`: List of records to share
- `agencyMemberAgencyMap`: Map of user ID to set of agency IDs
- `agencyInfoMap`: Map of agency ID to agency record
- `agencyWiseWrapper`: Map of agency ID to sharing maps wrapper
- `ownerIds`: Set of owner IDs
- `objectType`: Type of object being shared
- `branchFieldName`: Name of branch field (if applicable)
- `branchValue`: Value of branch field

**Methods**:

- `getOwnerId(SObject record)`: Gets owner ID from record
- `copy()`: Creates a copy of the context

### RI_SharingFactory

**Purpose**: Factory for creating share builders and strategies

**Key Methods**:

- `createShareBuilder(String objectType)`: Creates appropriate share builder
- `createSharingStrategy(String agencyType, String agencyName, String branchValue)`: Creates appropriate strategy
- `getObjectType(SObject record)`: Gets object type from SObject

**Supported Object Types**:

- `Account` → `RI_AccountShareBuilder`
- `VRNA__Policy__c` → `RI_PolicyShareBuilder`
- `Inbound_Lead_Form__c` → `RI_IBLFShareBuilder`
- `Partner__c` → `RI_PartnerShareBuilder`

**Supported Agency Types**:

- `Retail` / `Franchise` → `RI_RetailOrFranchiseSharingStrategy`
- `Platform` / `Hive` → `RI_PlatformOrHiveSharingStrategy`

### RI_SharingUtility

**Purpose**: Utility class for data access and agency member operations

**Key Methods**:

- `getAgencyMemberAgencyMap(Set<Id> ownerIds)`: Gets map of user IDs to agency IDs
- `getAllAgencyIds(Map<Id, Set<Id>> agencyMemberAgencyMap)`: Extracts all unique agency IDs
- `getAgencyInfoForAgencies(Set<Id> agencyIds)`: Gets agency information
- `getAgencyWiseAMSharingMapsWrapper(Set<Id> agencyIds)`: Gets sharing maps for agencies
- `getAgencyMembersOfAgency(Id agencyId)`: Gets agency members for a specific agency
- `getSharingMaps(List<Agency_Member__c> agencyMembersList)`: Builds sharing maps from agency members

**Inner Class**: `AMSharingMapsWrapper`

- Contains all maps and sets needed for sharing logic:
  - `agencyMembersOfAgency`: Set of agency member user IDs
  - `isAgencyMemberActiveUser`: Map of user ID to active status
  - `agencyMemberRoleMap`: Map of user ID to role
  - `agencyMembersWithManagersRoles`: Set of manager user IDs
  - `subProducerProducerIdMap`: Map of sub-producer to producer

### RI_ShareRecordInserter

**Purpose**: Handles DML operations for share records with error handling

**Key Methods**:

- `insertShares(List<SObject> shares)`: Inserts share records with partial success handling

**Features**:

- Uses `Database.insert(shares, false)` for partial success
- Logs detailed error information for failed records
- Returns `RI_SharingResult` with success/failure counts
- Declared `without sharing` to bypass sharing rules during insertion

### RI_SharingResult

**Purpose**: Wrapper class for sharing operation results

**Properties**:

- `successCount`: Number of successful shares
- `failureCount`: Number of failed shares
- `totalCount`: Total number of shares attempted
- `errorMessage`: Error message if operation failed
- `hasErrors`: Boolean indicating if errors occurred

**Methods**:

- `markAsHavingErrors()`: Marks result as having errors
- `clearErrors()`: Clears error flag
- `isSuccess()`: Checks if operation was successful

### RI_SharingConfig

**Purpose**: Configuration constants for the framework

**Constants**:

- Access Levels: `ACCESS_LEVEL_EDIT`, `ACCESS_LEVEL_READ`
- Row Cause: `ROW_CAUSE_MANUAL`
- Object Types: `OBJECT_TYPE_ACCOUNT`, `OBJECT_TYPE_POLICY`, `OBJECT_TYPE_IBLF`, `OBJECT_TYPE_PARTNER`
- Branch Fields: `BRANCH_FIELD_ACCOUNT`, `BRANCH_FIELD_POLICY`
- Branch Values: `BRANCH_VALUE_PLATFORM`

**Methods**:

- `getBranchFieldName(String objectType)`: Returns branch field name for object type

---

## Sharing Strategies

### RI_RetailOrFranchiseSharingStrategy

**Purpose**: Implements sharing logic for Retail and Franchise agencies

**Sharing Rules**:

1. Only processes records where branch matches agency name (if branch field exists)
2. Shares with all active agency members in the same agency
3. Excludes sub-producers from sharing
4. Excludes the record owner from sharing

**Logic Flow**:

1. For each record, validate branch matching (if applicable)
2. For each agency the owner belongs to:
   - Get agency members
   - Filter active members (excluding sub-producers and owner)
   - Generate shares for each member

### RI_PlatformOrHiveSharingStrategy

**Purpose**: Implements sharing logic for Platform and Hive agencies

**Sharing Rules**:

1. Only processes records where branch is "Platform" (if branch field exists)
2. Shares with agency managers
3. If owner is a sub-producer, also shares with their producer

**Logic Flow**:

1. For each record, validate branch is "Platform" (if applicable)
2. For each agency the owner belongs to:
   - Share with all agency managers (excluding owner)
   - If owner is sub-producer, share with their producer

---

## Batch Processing

### RI_AbstractSharingBatch

**Purpose**: Abstract base class for batch sharing operations

**Template Methods**:

- `start(Database.BatchableContext bc)`: Returns query locator (calls `buildQueryLocator()`)
- `execute(Database.BatchableContext bc, List<SObject> scope)`: Processes batch chunk
- `finish(Database.BatchableContext bc)`: Called after all batches complete

**Abstract Methods** (must be implemented by subclasses):

- `buildQueryLocator()`: Returns query locator for records to process
- `generateShares(List<SObject> scope)`: Generates shares for batch chunk
- `createShareBuilder()`: Creates appropriate share builder

**Initialization**:

- Constructor takes agency ID
- Loads agency information
- Builds sharing maps for agency members
- Creates share builder

### Concrete Batch Implementations

#### RI_AccountSharingBatch

- **Query**: Accounts owned by agency members, filtered by branch
- **Retail/Franchise**: Filters by agency name in branch field
- **Platform/Hive**: Filters by "Platform" in branch field

#### RI_PolicySharingBatch

- **Query**: Policies owned by agency members, filtered by branch
- **Retail/Franchise**: Filters by agency name in branch field
- **Platform/Hive**: Filters by "Platform" in branch field

#### RI_IBLFSharingBatch

- **Query**: Inbound Lead Forms owned by agency members
- **No branch filtering**: IBLF doesn't have branch field

#### RI_PartnerSharingBatch

- **Query**: Partners owned by agency members
- **No branch filtering**: Partner doesn't have branch field

### RI_SharingRouter

**Purpose**: Router class for executing sharing batches

**Key Methods**:

- `invokeSharingBatch(List<RecordIdList> recordIdList)`: Invocable method for Flow integration
- `invokeAccountBatch(Id recordId)`: Invokes account sharing batch
- `invokePolicyBatch(Id recordId)`: Invokes policy sharing batch
- `invokeIBLFBatch(Id recordId)`: Invokes IBLF sharing batch
- `invokePartnerBatch(Id recordId)`: Invokes partner sharing batch

**Usage in Flow**:

The `invokeSharingBatch` method is marked with `@InvocableMethod` and can be called from Salesforce Flows to initiate all sharing batches for an agency.

---

## Integration Points

### Trigger Integration

**Pattern**: Use `RI_SharingHelper` static methods in trigger handlers

**Example**:

```apex
trigger AccountTrigger on Account (after insert, after update) {
    if (Trigger.isAfter && (Trigger.isInsert || Trigger.isUpdate)) {
        RI_SharingHelper.shareAccountsWithAgencyMembers(Trigger.new);
    }
}
```

### Flow Integration

**Pattern**: Use `RI_SharingRouter.invokeSharingBatch()` in Flows

**Example Flow Action**:

- Action Type: Apex Action
- Class: `RI_SharingRouter`
- Method: `invokeSharingBatch`
- Input: Agency Record ID

### Batch Job Invocation

**Pattern**: Use `RI_SharingRouter` static methods or direct batch instantiation

**Example**:

```apex
// Via router
RI_SharingRouter.invokeAccountBatch(agencyId);

// Direct instantiation
Database.executeBatch(new RI_AccountSharingBatch(agencyId));
```

### Dependencies

**External Classes**:

- `Logger`: Used for logging throughout the framework (must be available in org)
- `RI_Agency_Member`: Contains constants for agency types and roles (must be available in org)

**Custom Objects**:

- `Agency__c`: Agency object
- `Agency_Member__c`: Agency Member junction object
- `Account`, `VRNA__Policy__c`, `Inbound_Lead_Form__c`, `Partner__c`: Objects being shared

---

## Error Handling & Logging

### Error Handling Strategy

1. **Input Validation**: All public methods validate input parameters
2. **Try-Catch Blocks**: Critical operations wrapped in try-catch
3. **Partial Success**: DML operations use `Database.insert(shares, false)` for partial success
4. **Error Propagation**: Errors are logged and re-thrown for trigger context
5. **Custom Exceptions**: `RI_SharingFrameworkException` for framework-specific errors

### Logging Strategy

**Logging Points**:

- Method entry/exit
- Record counts
- Success/failure counts
- Error details with stack traces
- Batch job lifecycle events

**Logging Levels**:

- `Logger.info()`: General information, record counts
- `Logger.debug()`: Detailed debugging information
- `Logger.error()`: Errors and exceptions
- `Logger.warn()`: Warnings (e.g., partial failures)

**Example Logging**:

```apex
Logger.info('RI_SharingService.shareRecordsWithAgencyMembers() - Processing ' + 
            records.size() + ' ' + objectType + ' records');
```

### Error Recovery

- **Batch Jobs**: Errors in batch jobs are logged and job continues processing remaining records
- **Trigger Context**: Errors in triggers are logged and re-thrown to prevent silent failures
- **Partial DML Failures**: Failed share records are logged but don't prevent successful shares from being inserted

---

## Performance Considerations

### Optimization Strategies

1. **Bulk Operations**:

   - All operations process records in bulk
   - Share records are collected and inserted in a single DML operation

2. **Efficient Data Structures**:

   - Maps and Sets used for O(1) lookups
   - Agency member data loaded once and reused

3. **Query Optimization**:

   - Aggregate queries used where possible
   - `WITH SYSTEM_MODE` used to bypass sharing rules in utility queries
   - Batch queries use query locators for efficient chunking

4. **Context Building**:

   - Sharing context built once per operation
   - Agency member data loaded in bulk for all owners

5. **Share Deduplication**:

   - Framework doesn't explicitly deduplicate shares (Salesforce handles this)
   - Consider adding deduplication if performance issues arise

### Governor Limits

**Considerations**:

- **SOQL Queries**: Batch jobs use query locators (no 100-query limit)
- **DML Statements**: Share records inserted in bulk (200 record limit per DML)
- **CPU Time**: Batch jobs have 60,000ms CPU time limit
- **Heap Size**: Large record sets may require chunking

**Best Practices**:

- Process records in batches of 200 for DML operations
- Use batch jobs for large data sets
- Monitor governor limits in production

---

## Testing Strategy

### Test Coverage Requirements

- **Unit Tests**: All classes have corresponding test classes
- **Code Coverage**: Minimum 75% coverage (aim for 90%+)
- **Positive Tests**: Test successful sharing scenarios
- **Negative Tests**: Test error conditions and edge cases
- **Integration Tests**: Test end-to-end sharing flows

### Test Classes

#### RI_ShareBuilderTest

- Tests all share builder implementations
- Verifies share record structure and field values

#### RI_SharingFactoryTest

- Tests factory creation of builders and strategies
- Tests error handling for unsupported types

#### RI_SharingHelperTest

- Tests helper methods for all object types
- Tests policy-account owner sharing

#### RI_SharingFrameworkTest

- Utility class for test data creation
- Provides helper methods for creating test records

### Test Data Setup

**Required Test Data**:

- Test users with profiles
- Test agencies (Retail, Franchise, Platform, Hive)
- Test agency members
- Test accounts, policies, IBLFs, partners

**Test Scenarios**:

1. Retail agency sharing (all members)
2. Platform agency sharing (managers only)
3. Sub-producer sharing (producer access)
4. Branch filtering (retail agencies)
5. Account owner sharing (policies)
6. Error conditions (invalid data, missing relationships)

### Running Tests

```bash
# Run all sharing framework tests
sfdx force:apex:test:run -n "RI_ShareBuilderTest,RI_SharingFactoryTest,RI_SharingHelperTest" -r human

# Run with code coverage
sfdx force:apex:test:run -n "RI_ShareBuilderTest,RI_SharingFactoryTest,RI_SharingHelperTest" -c -r human
```

---

## Deployment Guide

### Pre-Deployment Checklist

- [ ] All test classes pass with >75% coverage
- [ ] Linting errors resolved
- [ ] Dependencies verified (Logger, RI_Agency_Member)
- [ ] Custom objects and fields exist in target org
- [ ] Sharing settings reviewed
- [ ] Performance tested with production-like data volumes

### Deployment Steps

1. **Deploy Framework Classes**:

   ```bash
   sfdx force:source:deploy -p force-app/main/sharingFramework
   ```

2. **Run Tests**:

   ```bash
   sfdx force:apex:test:run -n "RI_ShareBuilderTest,RI_SharingFactoryTest,RI_SharingHelperTest" -w 10
   ```

3. **Update Triggers**:
   - Update existing triggers to use `RI_SharingHelper` methods
   - Or create new trigger handlers that call framework methods

4. **Update Flows**:
   - Update existing flows to use `RI_SharingRouter.invokeSharingBatch()`
   - Or create new flows for batch sharing

5. **Verify Integration**:
   - Test trigger-based sharing
   - Test batch-based sharing
   - Test flow-based batch invocation

### Post-Deployment Verification

- [ ] Trigger sharing works for all object types
- [ ] Batch jobs can be executed successfully
- [ ] Flow integration works
- [ ] Logs are being generated correctly
- [ ] Share records are created correctly
- [ ] No governor limit errors

### Rollback Plan

1. Revert trigger changes to use old sharing classes
2. Revert flow changes to use old batch classes
3. Keep framework classes deployed (they won't interfere if not called)

---

## Maintenance & Extensibility

### Adding New Object Types

1. **Create Share Builder**:

   ```apex
   public class RI_NewObjectShareBuilder extends RI_AbstractShareBuilder {
       public override SObject buildShare(Id recordId, Id userOrGroupId, String accessLevel) {
           return new NewObject__Share(
               ParentId = recordId,
               UserOrGroupId = userOrGroupId,
               AccessLevel = accessLevel,
               RowCause = this.rowCause
           );
       }
   }
   ```

2. **Update RI_SharingFactory**:

   ```apex
   private static Map<String, Type> shareBuilderMap = new Map<String, Type>{
       // ... existing mappings
       'NewObject__c' => RI_NewObjectShareBuilder.class
   };
   ```

3. **Update RI_SharingConfig**:

   ```apex
   public static final String OBJECT_TYPE_NEW_OBJECT = 'NewObject__c';
   ```

4. **Add Helper Method**:

   ```apex
   public static void shareNewObjectsWithAgencyMembers(List<NewObject__c> records) {
       List<SObject> sObjects = records != null ? new List<SObject>(records) : null;
       new AgencyMemberSharingOperation('shareNewObjectsWithAgencyMembers', 'new objects', sObjects).execute();
   }
   ```

5. **Create Batch Class** (if needed):

   ```apex
   public class RI_NewObjectSharingBatch extends RI_AbstractSharingBatch {
       protected override Database.QueryLocator buildQueryLocator() {
           // Query implementation
       }
       
       protected override List<SObject> generateShares(List<SObject> scope) {
           // Share generation logic
       }
       
       protected override RI_IShareBuilder createShareBuilder() {
           return new RI_NewObjectShareBuilder();
       }
   }
   ```

### Adding New Sharing Strategies

1. **Create Strategy Class**:

   ```apex
   public class RI_CustomSharingStrategy implements RI_ISharingStrategy {
       public List<SObject> generateShares(RI_SharingContext context, RI_IShareBuilder shareBuilder) {
           // Custom sharing logic
       }
   }
   ```

2. **Update RI_SharingFactory**:

   ```apex
   public static RI_ISharingStrategy createSharingStrategy(String agencyType, String agencyName, String branchValue) {
       // ... existing logic
       else if (agencyType == 'CustomType') {
           return new RI_CustomSharingStrategy();
       }
   }
   ```

### Modifying Sharing Rules

**Retail Strategy**:

- Modify `RI_RetailOrFranchiseSharingStrategy.generateRetailOrFranchiseShares()` method

**Platform/Hive Strategy**:

- Modify `RI_PlatformOrHiveSharingStrategy.generatePlatformOrHiveShares()` method

### Performance Tuning

1. **Batch Size**: Adjust batch size in `Database.executeBatch()` calls
2. **Query Optimization**: Optimize queries in batch classes
3. **Data Caching**: Consider caching agency member data if frequently accessed
4. **Chunking**: Implement chunking for very large record sets

### Monitoring

**Key Metrics to Monitor**:

- Share record creation success rate
- Batch job execution time
- Governor limit usage
- Error rates in logs
- Trigger execution time

**Tools**:

- Salesforce Debug Logs
- Apex Execution Logs
- Custom logging (if Logger class supports it)
- Salesforce Monitoring Dashboard

---

## Appendix

### Class Reference

#### Interfaces Section

- `RI_IShareBuilder`
- `RI_ISharingStrategy`

#### Abstract Classes Section

- `RI_AbstractShareBuilder`
- `RI_AbstractSharingBatch`

#### Core Classes Section

- `RI_SharingService`
- `RI_SharingHelper`
- `RI_SharingFactory`
- `RI_SharingContext`
- `RI_SharingConfig`
- `RI_SharingUtility`
- `RI_ShareRecordInserter`
- `RI_SharingResult`
- `RI_SharingFrameworkException`
- `RI_SharingRouter`

#### Share Builders Section

- `RI_AccountShareBuilder`
- `RI_PolicyShareBuilder`
- `RI_IBLFShareBuilder`
- `RI_PartnerShareBuilder`

#### Sharing Strategies Section

- `RI_RetailOrFranchiseSharingStrategy`
- `RI_PlatformOrHiveSharingStrategy`

#### Batch Classes Section

- `RI_AccountSharingBatch`
- `RI_PolicySharingBatch`
- `RI_IBLFSharingBatch`
- `RI_PartnerSharingBatch`

#### Test Classes Section

- `RI_ShareBuilderTest`
- `RI_SharingFactoryTest`
- `RI_SharingHelperTest`
- `RI_SharingFrameworkTest`
- `RI_SharingServiceTest`
- `RI_SharingUtilityTest`
- `RI_SharingContextTest`
- `RI_SharingConfigTest`
- `RI_SharingResultTest`
- `RI_ShareRecordInserterTest`
- `RI_SharingRouterTest`
- `RI_SharingBatchTest`
- `RI_RetailOrFranchiseSharingStrategyTest`
- `RI_PlatformOrHiveSharingStrategyTest`

### Constants Reference

**Agency Types** (from `RI_Agency_Member`):

- `AGENCY_MEMBER_TYPE_RETAIL`
- `AGENCY_MEMBER_TYPE_FRANCHISE`
- `AGENCY_MEMBER_TYPE_PLATFORM`
- `AGENCY_MEMBER_TYPE_HIVE`

**Agency Member Roles** (from `RI_Agency_Member`):

- `AGENCY_MEMBER_ROLE_SUB_PRODUCER`
- `MANAGER_ROLES` (Set of manager role strings)

**Agency Status** (from `RI_Agency_Member`):

- `AGENCY_MEMBER_STATUS_ACTIVE`

### Common Patterns

#### Trigger Handler Pattern

```apex
trigger ObjectTrigger on Object__c (after insert, after update) {
    if (Trigger.isAfter && (Trigger.isInsert || Trigger.isUpdate)) {
        RI_SharingHelper.shareObjectsWithAgencyMembers(Trigger.new);
    }
}
```

#### Batch Invocation Pattern

```apex
// Single batch
Database.executeBatch(new RI_AccountSharingBatch(agencyId));

// All batches via router
RI_SharingRouter.invokeSharingBatch(new List<RI_SharingRouter.RecordIdList>{
    new RI_SharingRouter.RecordIdList{ recordId = agencyId }
});
```

#### Custom Sharing Logic Pattern

```apex
RI_SharingContext context = new RI_SharingContext();
// Populate context...

RI_IShareBuilder builder = RI_SharingFactory.createShareBuilder('Account');
RI_ISharingStrategy strategy = RI_SharingFactory.createSharingStrategy('Retail', 'Agency Name', 'Branch');

List<SObject> shares = strategy.generateShares(context, builder);
RI_SharingResult result = RI_ShareRecordInserter.insertShares(shares);
```

---

## Version History

| Version | Date       | Changes                                                                  |
|---------|------------|--------------------------------------------------------------------------|
| 1.0.0   | 2025-01-02 | Initial implementation                                                   |

---

## Support & Contact

For questions or issues with the Sharing Framework, please contact the development team or refer to the codebase documentation.
