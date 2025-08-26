// policyDataMapper.js - Local copy for ri_policyUploadAndPreview component

export const PERSONAL_KEYS = [
  'firstName', 'lastName', 'homeNumber', 'mobileNumber', 'email', 'leadSource',
  'street', 'city', 'state', 'zip',
  'policyNumber', 'policyType', 'effectiveDate', 'expirationDate',
  'premium', 'carrier', 'otherDetails'
];

export const COMMERCIAL_KEYS = [
  'companyName', 'businessStartDate', 'firstName', 'lastName', 'businessNumber', 'mobileNumber', 'email', 'leadSource',
  'naicsCode', 'street', 'city', 'state', 'zip',
  'policyNumber', 'policyType', 'effectiveDate', 'expirationDate',
  'premium', 'carrier', 'otherDetails'
];

function get(obj, path, fallback = '') {
  if (!obj || !path) {
    console.log(`[get] Path '${path}' not found, returning fallback:`, fallback);
    return fallback;
  }
  const parts = path.replace(/\[(\w+)\]/g, '.$1').split('.');
  let result = obj;
  for (const part of parts) {
    if (result && typeof result === 'object' && part in result) {
      result = result[part];
    } else {
      console.log(`[get] Path '${path}' not found at part '${part}', returning fallback:`, fallback);
      return fallback;
    }
  }
  console.log(`[get] Path '${path}' resolved to:`, result);
  return result ?? fallback;
}

function parseName(nameStr) {
  if (!nameStr) {
    console.log('[parseName] No name string provided.');
    return { firstName: '', lastName: '' };
  }
  const parts = nameStr.trim().split(/\s+/);
  let result;
  if (parts.length === 1) {
    result = { firstName: parts[0], lastName: '' };
  } else {
    result = { firstName: parts[0], lastName: parts.slice(1).join(' ') };
  }
  console.log(`[parseName] Parsed '${nameStr}' to:`, result);
  return result;
}

function parseAddress(addrStr) {
  if (!addrStr) {
    console.log('[parseAddress] No address string provided.');
    return { street: '', city: '', state: '', zip: '' };
  }
  const match = addrStr.match(/^(.+?)\s+([A-Za-z\s]+),\s*([A-Z]{2})\s*(\d{5})$/);
  if (match) {
    const result = {
      street: match[1],
      city: match[2].trim(),
      state: match[3],
      zip: match[4]
    };
    console.log(`[parseAddress] Regex match for '${addrStr}':`, result);
    return result;
  }
  const parts = addrStr.split(',');
  if (parts.length === 3) {
    const result = {
      street: parts[0].trim(),
      city: parts[1].trim(),
      state: parts[2].slice(0, 2).trim(),
      zip: parts[2].slice(2).trim()
    };
    console.log(`[parseAddress] Fallback split for '${addrStr}':`, result);
    return result;
  }
  console.log(`[parseAddress] Could not parse '${addrStr}', returning empty fields.`);
  return { street: '', city: '', state: '', zip: '' };
}

function cleanDate(dateStr) {
  if (!dateStr) {
    console.log('[cleanDate] No date string provided.');
    return '';
  }
  const match = dateStr.match(/^(\d{2}\/\d{2}\/\d{4})/);
  const result = match ? match[1] : dateStr;
  console.log(`[cleanDate] Cleaned '${dateStr}' to:`, result);
  return result;
}

function joinArray(arr) {
  if (Array.isArray(arr)) {
    const result = arr.join('; ');
    console.log('[joinArray] Joined array to:', result);
    return result;
  }
  console.log('[joinArray] Not an array, returning empty string.');
  return '';
}

function extractPhone(str) {
  if (!str) {
    console.log('[extractPhone] No string provided.');
    return '';
  }
  const match = str.match(/(\d{3}[-.\s]?\d{3}[-.\s]?\d{4})/);
  const result = match ? match[1].replace(/[^\d]/g, '') : '';
  console.log(`[extractPhone] Extracted phone from '${str}':`, result);
  return result;
}

function parseCompanyInfo(str) {
  if (!str) {
    console.log('[parseCompanyInfo] No string provided.');
    return { companyName: '', businessStartDate: '' };
  }
  const dateMatch = str.match(/(\d{2}\/\d{2}\/\d{4})/);
  let businessStartDate = dateMatch ? dateMatch[1] : '';
  let companyName = str;
  if (businessStartDate) {
    companyName = str.split(businessStartDate)[0].trim();
  }
  const result = { companyName, businessStartDate };
  console.log(`[parseCompanyInfo] Parsed '${str}' to:`, result);
  return result;
}

function extractNaics(str) {
  if (!str) {
    console.log('[extractNaics] No string provided.');
    return '';
  }
  const match = str.match(/\b(\d{5,6})\b/);
  const result = match ? match[1] : '';
  console.log(`[extractNaics] Extracted NAICS from '${str}':`, result);
  return result;
}

export function mapJsonToData(data, lob) {
  if (!data || (lob !== 'Personal' && lob !== 'Commercial')) {
    console.log(`[mapJsonToData] Invalid data or LOB:`, { data, lob });
    return {};
  }

  // Helper to get nested value
  function getNested(obj, pathArr) {
    return pathArr.reduce((acc, key) => (acc && acc[key] !== undefined ? acc[key] : ''), obj);
  }

  if (lob === 'Personal') {
    // Name: Prefer "Contact Name", fallback to "Named Insured"
    let nameObj = parseName(get(data, 'Contact Name') || get(data, 'Named Insured'));
    // Address: Prefer "Property Location", fallback to "Mailing Address"
    let addrObj = parseAddress(get(data, 'Property Location') || get(data, 'Mailing Address'));
    // Phone numbers
    let homeNumber = get(data, 'Home Number');
    let mobileNumber = get(data, 'Mobile Number');
    // Email
    let email = get(data, 'Email');
    // Lead Source
    let leadSource = get(data, 'Lead Source');
    // Policy details
    let policyNumber = get(data, 'Policy Number');
    let policyType = get(data, 'Policy Type');
    let effectiveDate = cleanDate(get(data, 'Policy Start Date'));
    let expirationDate = cleanDate(get(data, 'Policy Expiration Date'));
    // Premium (from nested Premiums object if present)
    let premium = getNested(data, ['Premiums', 'Quote Total']) || getNested(data, ['Premiums', 'Premium Total']) || get(data, 'Premium');
    // Carrier
    let carrier = get(data, 'Carrier Name');
    // Other details
    let otherDetails = joinArray(get(data, 'Endorsements'));

    return {
      firstName: nameObj.firstName,
      lastName: nameObj.lastName,
      homeNumber,
      mobileNumber,
      email,
      leadSource,
      street: addrObj.street,
      city: addrObj.city,
      state: addrObj.state,
      zip: addrObj.zip,
      policyNumber,
      policyType,
      effectiveDate,
      expirationDate,
      premium,
      carrier,
      otherDetails
    };
  }

  if (lob === 'Commercial') {
    // Company name
    let companyName = get(data, 'Named Insured');
    // Date business started
    let businessStartDate = get(data, 'Date Business Started');
    // Contact name
    let nameObj = parseName(get(data, 'Contact Name'));
    // Business number
    let businessNumber = get(data, 'Business Number');
    // Mobile number
    let mobileNumber = get(data, 'Mobile Number');
    // Email
    let email = get(data, 'Email');
    // Lead Source
    let leadSource = get(data, 'Lead Source');
    // NAICS
    let naicsCode = get(data, 'NAICS') || get(data, 'NAICS Code');
    // Address: Prefer "Property Location", fallback to "Mailing Address"
    let addrObj = parseAddress(get(data, 'Property Location') || get(data, 'Mailing Address'));
    // Policy details
    let policyNumber = get(data, 'Policy Number');
    let policyType = get(data, 'Policy Type');
    let effectiveDate = cleanDate(get(data, 'Policy Start Date'));
    let expirationDate = cleanDate(get(data, 'Policy Expiration Date'));
    // Premium (from nested Premiums object if present)
    let premium = getNested(data, ['Premiums', 'Quote Total']) || getNested(data, ['Premiums', 'Premium Total']) || get(data, 'Premium');
    // Carrier
    let carrier = get(data, 'Carrier Name');
    // Other details
    let otherDetails = joinArray(get(data, 'Endorsements'));

    return {
      companyName,
      businessStartDate,
      firstName: nameObj.firstName,
      lastName: nameObj.lastName,
      businessNumber,
      mobileNumber,
      email,
      leadSource,
      naicsCode,
      street: addrObj.street,
      city: addrObj.city,
      state: addrObj.state,
      zip: addrObj.zip,
      policyNumber,
      policyType,
      effectiveDate,
      expirationDate,
      premium,
      carrier,
      otherDetails
    };
  }

  console.log('[mapJsonToData] No matching LOB, returning empty object.');
  return {};
} 