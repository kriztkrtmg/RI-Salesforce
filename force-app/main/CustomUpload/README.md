# CustomUpload - Data Import Tool

A comprehensive Salesforce Lightning Web Component for importing CSV data into any Salesforce object dynamically.

## Folder Structure

```
force-app/main/CustomUpload/
├── classes/
│   ├── DataImportController.cls
│   ├── DataImportController.cls-meta.xml
│   ├── SObjectDescribe.cls
│   ├── SObjectDescribe.cls-meta.xml
│   ├── SObjectFieldDescribe.cls
│   └── SObjectFieldDescribe.cls-meta.xml
├── lwc/
│   └── dataImportUpload/
│       ├── dataImportUpload.js
│       ├── dataImportUpload.html
│       ├── dataImportUpload.css
│       └── dataImportUpload.js-meta.xml
└── README.md
```

## Features

- **Dynamic Object Selection**: Choose any creatable Salesforce object
- **CSV File Upload**: Upload and process CSV files
- **Field Mapping**: Map CSV columns to Salesforce fields
- **Preview & Validation**: Preview data before import
- **Bulk Import**: Import multiple records efficiently
- **Error Handling**: Comprehensive error handling and validation

## Installation

1. **Deploy to Salesforce**:
   ```bash
   sfdx force:source:deploy -p force-app/main/CustomUpload/
   ```

2. **Add to Lightning Page**:
   - Go to Setup → Lightning App Builder
   - Edit or create a Lightning page
   - Add the `dataImportUpload` component to the page

## Usage

### Step 1: Select Object
- Choose the Salesforce object you want to import data into
- The component will load all available creatable objects

### Step 2: Upload CSV File
- Upload a CSV file with headers in the first row
- The component will process and validate the file

### Step 3: Map Fields
- Map CSV columns to Salesforce fields
- Only creatable fields are shown for the selected object

### Step 4: Preview & Import
- Preview the first 5 records to verify mapping
- Click "Import Records" to create the records

## CSV Format Requirements

- **Headers**: First row must contain column headers
- **Data**: Subsequent rows contain the actual data
- **Encoding**: UTF-8 encoding recommended
- **Delimiter**: Comma-separated values

### Example CSV Format:
```csv
Name,Phone,Industry,Type
Acme Corp,555-1234,Technology,Customer
Tech Solutions,555-5678,Manufacturing,Prospect
```

## Supported Objects

The component works with any Salesforce object that:
- Is creatable by the current user
- Is not a custom setting
- Has at least one creatable field

Common objects include:
- Account
- Contact
- Lead
- Opportunity
- Custom Objects

## Apex Classes

### DataImportController
Main controller class with methods:
- `loadCSVData()` - Processes uploaded CSV files
- `getCreatableObjects()` - Gets all available objects
- `getFieldsForObject()` - Gets fields for selected object
- `insertRecords()` - Dynamically inserts records

### SObjectDescribe & SObjectFieldDescribe
Wrapper classes for data transfer between Apex and LWC.

## LWC Component

The `dataImportUpload` component provides:
- 4-step wizard interface
- Progress indicator
- Field mapping interface
- Data preview
- Import functionality

## Security

- Uses `with sharing` for proper sharing rules
- Validates object and field permissions
- Implements proper error handling
- Follows Salesforce security best practices

## Error Handling

The component includes comprehensive error handling for:
- Invalid object selection
- File upload failures
- Field mapping errors
- Data validation issues
- Import failures

## Customization

You can extend the functionality by:
- Adding custom validation logic
- Implementing field-specific processing
- Adding custom business rules
- Extending the UI with additional features

## Troubleshooting

### Common Issues:
1. **"Object not found" error**: Check object permissions
2. **"Field not found" error**: Verify field-level security
3. **"File upload failed" error**: Check file format and size
4. **"Import failed" error**: Review data validation rules

### Debug Information:
Check debug logs in Setup → Debug → Debug Logs for detailed error information. 