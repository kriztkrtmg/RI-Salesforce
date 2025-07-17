// proposalDataMapper.js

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

  if (lob === 'Personal') {
    let nameObj = parseName(get(data, 'NamedInsured.Name') || get(data, 'Applicant Information', '').split(/\d/)[0]);
    let addrObj = parseAddress(get(data, 'NamedInsured.Address') || get(data, 'Property Address') || get(data, 'Applicant Information', '').replace(/^[^0-9]+/, ''));
    let homeNumber = get(data, 'Drivers[0].HomePhone') || extractPhone(get(data, 'Applicant Information'));
    let mobileNumber = get(data, 'Drivers[0].MobilePhone') || '';
    let email = get(data, 'NamedInsured.Email');
    let policyNumber = get(data, 'Policy Number');
    let policyType = get(data, 'Policy Type') || get(data, 'policy_type');
    let effectiveDate = cleanDate(get(data, 'Effective Date'));
    let expirationDate = cleanDate(get(data, 'Expiration Date'));
    let premium = get(data, 'Base Premium') || get(data, 'Total Estimated Policy Premium, Fees and Taxes');
    let carrier = get(data, 'Insurer');
    let otherDetails = joinArray(get(data, 'Endorsements'));

    const result = {
      firstName: nameObj.firstName,
      lastName: nameObj.lastName,
      homeNumber,
      mobileNumber,
      email: email || '',
      leadSource: '',
      street: addrObj.street,
      city: addrObj.city,
      state: addrObj.state,
      zip: addrObj.zip,
      policyNumber: policyNumber || '',
      policyType: policyType || '',
      effectiveDate: effectiveDate || '',
      expirationDate: expirationDate || '',
      premium: premium || '',
      carrier: carrier || '',
      otherDetails: otherDetails || ''
    };
    console.log('[mapJsonToData] Personal result:', result);
    return result;
  }

  if (lob === 'Commercial') {
    let companyInfo = parseCompanyInfo(get(data, 'NamedInsured.Name') || get(data, 'Applicant Information'));
    let nameObj = parseName(get(data, 'Contact.Name') || get(data, 'Applicant Information', '').split(/\d/)[0]);
    let addrObj = parseAddress(get(data, 'NamedInsured.Address') || get(data, 'Property Address') || get(data, 'Applicant Information', '').replace(/^[^0-9]+/, ''));
    let businessNumber = get(data, 'BusinessPhone') || extractPhone(get(data, 'Applicant Information'));
    let mobileNumber = get(data, 'MobilePhone') || '';
    let email = get(data, 'Contact.Email') || get(data, 'NamedInsured.Email');
    let naicsCode = get(data, 'NAICS') || extractNaics(get(data, 'Applicant Information'));
    let policyNumber = get(data, 'Policy Number');
    let policyType = get(data, 'Policy Type') || get(data, 'policy_type');
    let effectiveDate = cleanDate(get(data, 'Effective Date'));
    let expirationDate = cleanDate(get(data, 'Expiration Date'));
    let premium = get(data, 'Base Premium') || get(data, 'Total Estimated Policy Premium, Fees and Taxes');
    let carrier = get(data, 'Insurer');
    let otherDetails = joinArray(get(data, 'Endorsements'));

    const result = {
      companyName: companyInfo.companyName,
      businessStartDate: companyInfo.businessStartDate,
      firstName: nameObj.firstName,
      lastName: nameObj.lastName,
      businessNumber,
      mobileNumber,
      email: email || '',
      leadSource: '',
      naicsCode: naicsCode || '',
      street: addrObj.street,
      city: addrObj.city,
      state: addrObj.state,
      zip: addrObj.zip,
      policyNumber: policyNumber || '',
      policyType: policyType || '',
      effectiveDate: effectiveDate || '',
      expirationDate: expirationDate || '',
      premium: premium || '',
      carrier: carrier || '',
      otherDetails: otherDetails || ''
    };
    console.log('[mapJsonToData] Commercial result:', result);
    return result;
  }

  console.log('[mapJsonToData] No matching LOB, returning empty object.');
  return {};
} 