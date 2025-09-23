/**
 * Utility functions for prefill data processing and address parsing
 */

/**
 * Map extracted account data to Salesforce account format
 */
export function mapAccountData(extractedAccount) {
    try {
        // Parse the name field to extract first and last name
        const fullName = extractedAccount.name || '';
        const nameParts = fullName.split(' ').filter(part => part.trim() !== '');
        const firstName = nameParts[0] || '';
        const lastName = nameParts.slice(1).join(' ') || '';
        
        // Parse the mailing address into components
        const mailingAddress = extractedAccount.mailingAddress || '';
        const addressComponents = parseAddress(mailingAddress);
        
        // Map to Salesforce account format
        const mappedData = {
            VRNA__First_Name__c: firstName,
            VRNA__Last_Name__c: lastName,
            Phone: extractedAccount.phone || '',
            VRNA__Email__c: extractedAccount.email || '',
            ShippingStreet: addressComponents.street,
            ShippingCity: addressComponents.city,
            ShippingStateCode: addressComponents.state,
            ShippingPostalCode: addressComponents.postalCode,
            ShippingCountry: addressComponents.country || 'United States',
            // Add other fields as needed
            Name: fullName
        };
        
        return mappedData;
        
    } catch (error) {
        console.error('Error mapping account data:', error);
        return extractedAccount; // Return original data if mapping fails
    }
}

/**
 * Parse comma-separated address into components
 */
export function parseAddress(addressString) {
    try {
        if (!addressString) {
            return { street: '', city: '', state: '', postalCode: '', country: 'United States' };
        }
        
        // Split by comma and clean up
        const parts = addressString.split(',').map(part => part.trim());
        
        let street = '';
        let city = '';
        let state = '';
        let postalCode = '';
        let country = 'United States';
        
        if (parts.length >= 1) {
            street = parts[0];
        }
        if (parts.length >= 2) {
            const cityPart = parts[1];
            
            // Check if city field contains state/province and postal code (like "ON L322A6")
            const cityStateZipMatch = cityPart.match(/^([A-Z]{2})\s+([A-Z]\d{2}[A-Z]\d)$/);
            if (cityStateZipMatch) {
                // This is actually state + postal code, not city
                state = cityStateZipMatch[1];
                postalCode = cityStateZipMatch[2];
                country = 'Canada';
                city = ''; // Clear city since this was actually state/postal
            } else {
                city = cityPart;
            }
        }
        if (parts.length >= 3) {
            const stateZipPart = parts[2].trim();
            
            // Try different patterns for state/province and postal code
            // Pattern 1: "FL 33971-5575" (US format)
            let stateZipMatch = stateZipPart.match(/^([A-Z]{2})\s+(.+)$/);
            if (stateZipMatch) {
                state = stateZipMatch[1];
                postalCode = stateZipMatch[2];
            } else {
                    // Pattern 2: "ON L322A6" (Canadian format - province + postal code)
                    stateZipMatch = stateZipPart.match(/^([A-Z]{2})\s+([A-Z]\d{2}[A-Z]\d)$/);
                if (stateZipMatch) {
                    state = stateZipMatch[1];
                    postalCode = stateZipMatch[2];
                    country = 'Canada';
                } else {
                    // Pattern 3: "L322A6" (just postal code, might be in city field)
                    const postalCodeMatch = stateZipPart.match(/^([A-Z]\d{2}[A-Z]\d)$/);
                    if (postalCodeMatch) {
                        postalCode = postalCodeMatch[1];
                        country = 'Canada';
                    } else {
                        // Pattern 4: "33971-5575" (just US ZIP code)
                        const zipMatch = stateZipPart.match(/^(\d{5}(-\d{4})?)$/);
                        if (zipMatch) {
                            postalCode = zipMatch[1];
                        } else {
                            // Fallback: treat as state if it's 2 letters
                            if (stateZipPart.length === 2 && /^[A-Z]{2}$/.test(stateZipPart)) {
                                state = stateZipPart;
                            } else {
                                // Last resort: treat as postal code
                                postalCode = stateZipPart;
                            }
                        }
                    }
                }
            }
        }
        
        // If we have a Canadian postal code, set country to Canada
        if (postalCode && /^[A-Z]\d{2}[A-Z]\d$/.test(postalCode)) {
            country = 'Canada';
        }
        
        const result = { street, city, state, postalCode, country };
        return result;
        
    } catch (error) {
        console.error('Error parsing address:', error);
        return { street: addressString, city: '', state: '', postalCode: '', country: 'United States' };
    }
}

/**
 * Map extracted policy data to Salesforce policy format
 */
export async function mapPolicyData(extractedPolicy, lookupCarrierAccountApex) {
    try {
        // Format dates for Salesforce (remove time portion)
        const formatDate = (dateString) => {
            if (!dateString) return '';
            // Remove time portion if present (e.g., "5/28/2025 12:01am" -> "5/28/2025")
            return dateString.split(' ')[0];
        };
        
        // Clean premium amount (remove $ and commas)
        const cleanPremium = (premiumString) => {
            if (!premiumString) return '';
            return premiumString.replace(/[$,]/g, '');
        };
        
        // Look up carrier Account ID
        let carrierAccountId = '';
        if (extractedPolicy.carrierName) {
            carrierAccountId = await lookupCarrierAccount(extractedPolicy.carrierName, lookupCarrierAccountApex);
        }
        
        // Extract Agency Code from extracted policy data
        const agencyCode = extractedPolicy.agencyCode || '';
        
        // Map to Salesforce policy format
        const mappedData = {
            VRNA__Policy_Type__c: extractedPolicy.policyType || '',
            VRNA__Policy_Number__c: extractedPolicy.policyNumber || '',
            VRNA__Issuing_Carrier__c: carrierAccountId, // Use Account ID instead of name
            VRNA__Effective_Date__c: formatDate(extractedPolicy.policyStartDate),
            VRNA__Expiration_Date__c: formatDate(extractedPolicy.policyExpirationDate),
            Date_Bound__c: formatDate(extractedPolicy.policyStartDate), // Policy bound date is the same as start date
            VRNA__Initial_Premium_Amount__c: cleanPremium(extractedPolicy.totalPremium),
            VRNA__Agency_Code__c: agencyCode, // Add Agency Code field
            // Add other fields as needed
            Name: extractedPolicy.policyNumber || ''
        };
        
        return mappedData;
        
    } catch (error) {
        console.error('Error mapping policy data:', error);
        return extractedPolicy; // Return original data if mapping fails
    }
}

/**
 * Look up carrier Account by name
 */
export async function lookupCarrierAccount(carrierName, lookupCarrierAccountApex) {
    try {
        if (!carrierName) {
            return '';
        }
        
        // Call Apex method to lookup carrier Account
        const accountId = await lookupCarrierAccountApex({ carrierName: carrierName });
        
        return accountId || '';
        
    } catch (error) {
        console.error('🔍 DEBUG: Error in lookupCarrierAccount:', error);
        return '';
    }
}
