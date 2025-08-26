# RI Policy Upload and Preview Component

A Lightning Web Component that allows users to upload PDF or DOCX documents, process them via an external API, and preview the results with account matching capabilities.

## Features

- **File Upload**: Drag & drop or click to upload PDF/DOCX files
- **File Validation**: Enforces single file, type validation, and size limits (15MB default)
- **Processing Overlay**: Shows spinner and message during document processing
- **Document Preview**: 
  - PDF files: Embedded preview using iframe
  - DOCX files: File card with download option
- **Account Matching**: Automatically finds matching accounts based on extracted data
- **Prefill Functionality**: Emits parsed JSON data for form population
- **Responsive Design**: Mobile-friendly interface

## Usage

### Basic Implementation

```html
<c-ri-policy-upload-and-preview
    max-file-size="15728640"
    selected-lob="Personal"
    onprefill={handlePrefill}
    onaccountselect={handleAccountSelect}>
</c-ri-policy-upload-and-preview>
```

### Event Handling

```javascript
// Handle prefill event
handlePrefill(event) {
    const { payload, selectedAccountId } = event.detail;
    console.log('JSON Payload:', payload);
    console.log('Selected Account ID:', selectedAccountId);
    
    // Use payload to populate your form fields
    this.populateForm(payload);
}

// Handle account selection
handleAccountSelect(event) {
    const accountId = event.detail.accountId;
    console.log('Selected Account:', accountId);
}
```

// Handle prefill event
handlePrefill(event) {
    const { payload, selectedAccountId } = event.detail;
    console.log('JSON Payload:', payload);
    console.log('Selected Account ID:', selectedAccountId);
    
    // Use payload to populate your form fields
    this.populateForm(payload);
}

// Handle account selection
handleAccountSelect(event) {
    const accountId = event.detail.accountId;
    console.log('Selected Account:', accountId);
}
```

## Configuration

### Properties

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `maxFileSize` | Integer | 15728640 (15MB) | Maximum file size in bytes |
| `selectedLob` | String | "Personal" | Line of Business: "Personal" or "Commercial" |

### Events

| Event | Detail | Description |
|-------|--------|-------------|
| `prefill` | `{ payload, selectedAccountId }` | Fired when Prefill button is clicked |
| `accountselect` | `{ accountId }` | Fired when an account pill is selected/deselected |

## Setup Requirements

### Named Credential

Create a Named Credential named `PolicyParser` with:
- **Endpoint**: Your external API endpoint
- **Authentication**: Configure as needed for your API
- **Protocol**: HTTPS recommended

### Integration

The component is completely self-contained and includes:
- Uses `RI_SmartProposalTokenService.getBearerToken()` for authentication
- Calls the Renegade Insurance API endpoints
- Includes local `policyDataMapper` for JSON mapping (no external dependencies)
- Supports both Personal and Commercial LOBs
- Automatically extracts account matches from processed data

### External API Response Format

The external API should return JSON in this format:

```json
{
  "accountName": "Company Name",
  "policyNumber": "POL123456",
  "premium": 1500.00,
  "effectiveDate": "2024-01-01",
  "expirationDate": "2025-01-01",
  "coverageType": "Commercial General Liability"
}
```

## Styling

The component uses a light blue theme with:
- **Border**: #CFE3FF
- **Background**: #F7FBFF
- **Text**: #1C2731 (headings), #64748B (subtext)
- **Brand Color**: Salesforce brand blue for buttons

## Security Considerations

- File type validation on both client and server
- File size limits enforced
- FLS checks for Account data access
- WITH SECURITY_ENFORCED in SOQL queries
- Input sanitization and validation

## Testing

Run the test class `RI_DocumentProcessingControllerTest` to verify:
- Successful document processing
- Account matching functionality
- Error handling scenarios
- Input validation
- API failure handling

## Browser Support

- Modern browsers with ES6+ support
- File API support for drag & drop
- Blob URL support for file previews

## Troubleshooting

### Common Issues

1. **File not uploading**: Check file type and size limits
2. **API call failing**: Verify Named Credential configuration
3. **No account matches**: Ensure Account.Name field is accessible
4. **Preview not showing**: Check iframe sandbox settings for PDFs

### Debug Mode

Enable debug logging in the Apex controller by checking debug logs for:
- API request/response details
- Account lookup queries
- Error messages 