/**
 * @description Utility class for parsing, transforming, and formatting raw LLM responses
 *              into Salesforce-compliant Rich Text HTML.
 *
 *              KEY FEATURES:
 *              - Extracts ONLY the first response option if multiple options are present
 *              - Converts Markdown to HTML (bold, italic, lists, headings)
 *              - Sanitizes to Salesforce-safe tags only: <p>, <br>, <strong>, <em>, <ul>, <ol>, <li>
 *              - Removes scripts, styles, event handlers, and unsafe attributes
 *              - Handles mixed HTML/Markdown content gracefully
 *
 *              EDGE CASES HANDLED:
 *              - Missing "Option 1" label: treats entire content as single response
 *              - Malformed option labels: uses flexible matching to detect variants
 *              - Mixed formats: processes HTML first, then Markdown remnants
 *              - Empty/null input: returns empty string
 *
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
public with sharing class RI_AgentBioRichTextFormatter {
    // ============================================================
    // CONSTANTS
    // ============================================================

    /** @description Option markers to detect multi-option LLM responses */
    private static final List<String> OPTION_MARKERS = new List<String>{
        'option 1',
        'option 2',
        'option 3',
        '**option 1',
        '**option 2',
        '**option 3',
        'option one',
        'option two',
        'option three'
    };

    /** @description Markers indicating meta/explanation content to remove */
    private static final List<String> META_MARKERS = new List<String>{
        '**when choosing',
        '**consider',
        '**note:',
        '**note**',
        '\nwhen choosing',
        '\nconsider the following',
        '\nnote:',
        '\nall options maintain',
        '\nthese options',
        '\ni hope',
        '\ni think',
        '\ni recommend',
        '\nfeel free to',
        '\nlet me know'
    };

    // ============================================================
    // PUBLIC API
    // ============================================================

    /**
     * @description Main entry point. Parses, transforms, and formats raw LLM responses
     *              into Salesforce-compliant Rich Text HTML.
     * @param rawResponse The raw String output from the LLM
     * @return String Valid, well-formed HTML safe for Salesforce Rich Text fields
     */
    public static String format(String rawResponse) {
        if (String.isBlank(rawResponse)) {
            return '';
        }

        // Step 0: Remove markdown code fences (```html, ```markdown, ```, etc.)
        String result = removeCodeFences(rawResponse);

        // Step 1: Extract first response option (discard others)
        result = extractFirstOption(result);

        // Step 2: Remove dangerous content (XSS prevention)
        result = removeDangerousContent(result);

        // Step 3: Convert Markdown to HTML
        result = convertMarkdownFormatting(result);

        // Step 4: Normalize line breaks
        result = normalizeLineBreaks(result);

        // Step 5: Process Markdown lists (before newline conversion)
        result = convertMarkdownLists(result);

        // Step 6: Convert newlines to HTML
        result = convertNewlinesToHtml(result);

        // Step 7: Sanitize HTML tags (whitelist approach)
        result = sanitizeHtmlTags(result);

        // Step 8: Clean up and normalize
        result = cleanupFormatting(result);

        // Step 9: Remove empty HTML tags
        result = removeEmptyHtmlTags(result);

        return String.isBlank(result) ? '' : result;
    }

    // ============================================================
    // CODE FENCE REMOVAL
    // ============================================================

    /**
     * @description Removes markdown code fences from LLM responses.
     *              Handles patterns like ```html, ```markdown, ``` at start and end.
     * @param input The input potentially containing code fences
     * @return String Input with code fences removed and trimmed
     */
    @TestVisible
    private static String removeCodeFences(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input.trim();

        // Remove opening code fence with optional language identifier
        // Matches: ```html, ```markdown, ```xml, ```, etc. at the start
        result = result.replaceAll('(?i)^```\\s*(html|markdown|xml|text)?\\s*\\n?', '');

        // Remove closing code fence at the end
        result = result.replaceAll('\\n?```\\s*$', '');

        return result.trim();
    }

    // ============================================================
    // MULTI-OPTION EXTRACTION
    // ============================================================

    /**
     * @description Extracts the first response option from LLM output containing multiple options.
     *              Detects patterns like "Option 1", "**Option 1**", "Option One", etc.
     *              If no options detected, returns the entire input (single response assumed).
     * @param input The raw LLM output potentially containing multiple options
     * @return String The first option's content only, or full input if no options detected
     */
    @TestVisible
    private static String extractFirstOption(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String lowerInput = input.toLowerCase();

        // Collect all option marker positions
        List<Integer> optionPositions = new List<Integer>();
        for (String marker : OPTION_MARKERS) {
            Integer pos = lowerInput.indexOf(marker);
            if (pos >= 0) {
                optionPositions.add(pos);
            }
        }

        optionPositions.sort();

        // If fewer than 2 options, treat as single response
        if (optionPositions.size() < 2) {
            return extractByAlternativeMarkers(input);
        }

        Integer startPos = optionPositions[0];
        Integer endPos = optionPositions[1];

        // Skip the Option 1 label safely
        String afterLabel = input.substring(startPos);
        Integer labelEnd = findEndOfOptionLabel(afterLabel);
        startPos += labelEnd;

        // Normalize endPos to include markdown (**Option 2**)
        while (endPos > 0) {
            String ch = input.substring(endPos - 1, endPos);
            if (ch == '*' || ch == ' ' || ch == '\n') {
                endPos--;
            } else {
                break;
            }
        }

        // Absolute safety guard — NEVER allow inverted substring
        if (startPos >= endPos) {
            return removeTrailingExplanations(input.substring(startPos).trim());
        }

        String firstOption = input.substring(startPos, endPos).trim();

        // Strip markdown artifacts (e.g. trailing "**")
        firstOption = firstOption.replaceAll('\\*+\\s*$', '').trim();

        return removeTrailingExplanations(firstOption);
    }

    /**
     * @description Finds the end position of an option label (e.g., "Option 1" or "**Option 1**")
     * @param text The text starting with the option label
     * @return Integer The position after the label ends
     */
    @TestVisible
    private static Integer findEndOfOptionLabel(String text) {
        if (String.isBlank(text)) {
            return 0;
        }

        // Explicit handling for **Option X**
        if (text.startsWith('**')) {
            Integer closing = text.indexOf('**', 2);
            if (closing > 2) {
                Integer endCount = closing + 2;

                // Skip colon, spaces, or newline
                while (endCount < text.length()) {
                    String ch = text.substring(endCount, endCount + 1);
                    if (ch == ':' || ch == ' ' || ch == '\n') {
                        endCount++;
                    } else {
                        break;
                    }
                }
                return endCount;
            }
        }

        // Fallback: heuristic termination
        Integer endPos = text.length();

        Integer newlinePos = text.indexOf('\n');
        if (newlinePos > 0) {
            endPos = Math.min(endPos, newlinePos + 1);
        }

        Integer colonPos = text.indexOf(':');
        if (colonPos > 0) {
            endPos = Math.min(endPos, colonPos + 1);
        }

        return endPos;
    }

    /**
     * @description Finds the earliest label terminator position.
     * @param text The text to search
     * @param defaultEnd The default end position (text length)
     * @return Integer The position of the earliest terminator
     */
    private static Integer findEarliestTerminator(String text, Integer defaultEnd) {
        Integer endPos = defaultEnd;

        // Check newline position
        Integer newlinePos = text.indexOf('\n');
        endPos = updateEndPosition(endPos, newlinePos, 1);

        // Check colon position (with newline handling)
        Integer colonPos = text.indexOf(':');
        if (colonPos > 0 && colonPos < endPos) {
            endPos = colonPos + 1;
            // If newline follows colon closely, use newline position
            if (newlinePos > colonPos && newlinePos < colonPos + 3) {
                endPos = newlinePos + 1;
            }
        }

        // Check closing ** position
        Integer closingStars = text.indexOf('**', 2);
        endPos = updateEndPosition(endPos, closingStars, 2);

        // Check parenthetical description (limit to 50 chars for label length)
        Integer parenClose = text.indexOf(')');
        if (parenClose > 0 && parenClose < 50 && (parenClose + 1) < text.length()) {
            endPos = parenClose + 1;
        }

        return endPos;
    }

    /**
     * @description Updates end position if new position is valid and earlier.
     * @param currentEnd The current end position
     * @param newPos The new position to consider
     * @param offset The offset to add to newPos
     * @return Integer The updated end position
     */
    private static Integer updateEndPosition(Integer currentEnd, Integer newPos, Integer offset) {
        if (newPos > 0 && newPos < currentEnd) {
            return newPos + offset;
        }
        return currentEnd;
    }

    /**
     * @description Attempts to extract first option using alternative markers when
     *              standard "Option X" labels aren't present.
     * @param input The input string to process
     * @return String The extracted first option or full input if no markers found
     */
    @TestVisible
    private static String extractByAlternativeMarkers(String input) {
        // Check for separator-divided sections (---, ***, ===)
        String separatorPattern = '(?m)^[-*=]{3,}\\s*$';
        List<String> sections = input.split(separatorPattern);

        if (sections.size() > 1) {
            for (String section : sections) {
                String trimmed = section.trim();
                if (String.isNotBlank(trimmed) && !isMetaContent(trimmed)) {
                    return trimmed;
                }
            }
        }

        return removeTrailingExplanations(input);
    }

    /**
     * @description Removes trailing explanatory/meta content from LLM responses.
     * @param input The input to clean
     * @return String Input with trailing meta content removed
     */
    @TestVisible
    private static String removeTrailingExplanations(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input;
        String lowerResult = result.toLowerCase();

        Integer earliestPos = result.length();
        for (String marker : META_MARKERS) {
            Integer pos = lowerResult.indexOf(marker);
            if (pos >= 0 && pos < earliestPos) {
                earliestPos = pos;
            }
        }

        if (earliestPos < result.length()) {
            result = result.substring(0, earliestPos).trim();
        }

        return result;
    }

    /**
     * @description Checks if content appears to be meta/explanatory rather than bio content.
     * @param content The content to check
     * @return Boolean True if content appears to be meta/explanation
     */
    @TestVisible
    private static Boolean isMetaContent(String content) {
        if (String.isBlank(content)) {
            return true;
        }

        String lower = content.toLowerCase();
        return lower.startsWith('when choosing') ||
            lower.startsWith('consider') ||
            lower.startsWith('note:') ||
            lower.startsWith('all options') ||
            lower.startsWith('these options') ||
            lower.contains('feel free to') ||
            lower.contains('let me know if');
    }

    // ============================================================
    // CONTENT SANITIZATION
    // ============================================================

    /**
     * @description Removes dangerous content like scripts, styles, and event handlers.
     * @param input The input to sanitize
     * @return String Input with dangerous content removed
     */
    @TestVisible
    private static String removeDangerousContent(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input;

        // Remove script tags and content
        result = result.replaceAll('(?i)<script[^>]*>.*?</script>', '');
        // Remove style tags and content
        result = result.replaceAll('(?i)<style[^>]*>.*?</style>', '');
        // Remove event handlers (onclick, onerror, onload, etc.)
        result = result.replaceAll('(?i)\\s+on\\w+\\s*=\\s*["\'][^"\']*["\']', '');
        // Remove javascript: URLs
        result = result.replaceAll('(?i)href\\s*=\\s*["\']javascript:[^"\']*["\']', '');

        return result;
    }

    // ============================================================
    // MARKDOWN CONVERSION
    // ============================================================

    /**
     * @description Converts Markdown formatting to HTML.
     * @param input The input with potential Markdown
     * @return String Input with Markdown converted to HTML
     */
    @TestVisible
    private static String convertMarkdownFormatting(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input;

        // Convert **bold** to <strong>
        result = result.replaceAll('\\*\\*([^*]+?)\\*\\*', '<strong>$1</strong>');

        // Convert *italic* to <em> (avoid matching **)
        result = result.replaceAll('(?<!\\*)\\*([^*\\n]+?)\\*(?!\\*)', '<em>$1</em>');

        // Convert Markdown headings (# Heading) to <strong>
        result = result.replaceAll('(?m)^#{1,6}\\s+(.+?)\\s*$', '<strong>$1</strong>');

        return result;
    }

    /**
     * @description Normalizes line breaks and converts separators.
     * @param input The input to normalize
     * @return String Input with normalized line breaks
     */
    @TestVisible
    private static String normalizeLineBreaks(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input;

        // Standardize line breaks to \n
        result = result.replaceAll('\\r\\n|\\r', '\n');

        // Convert separator lines to paragraph breaks
        result = result.replaceAll('(?m)^[-*=]{3,}\\s*$', '\n\n');

        return result;
    }

    /**
     * @description Converts Markdown-style lists to HTML lists.
     * @param input The input with potential Markdown lists
     * @return String Input with lists converted to HTML
     */
    @TestVisible
    private static String convertMarkdownLists(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        ListProcessingState state = new ListProcessingState();

        for (String line : input.split('\n')) {
            processListLine(line, state);
        }

        // Close any remaining open lists
        closeOpenLists(state);

        return String.join(state.processedLines, '\n');
    }

    /**
     * @description Processes a single line for list conversion.
     * @param line The line to process
     * @param state The current list processing state
     */
    private static void processListLine(String line, ListProcessingState state) {
        String trimmedLine = line.trim();
        ListItemType itemType = detectListItemType(trimmedLine);

        if (itemType == ListItemType.UNORDERED) {
            handleUnorderedListItem(trimmedLine, state);
        } else if (itemType == ListItemType.ORDERED) {
            handleOrderedListItem(trimmedLine, state);
        } else {
            handleNonListLine(line, state);
        }
    }

    /**
     * @description Detects the type of list item (if any) in the line.
     * @param trimmedLine The trimmed line to check
     * @return ListItemType The detected list item type
     */
    private static ListItemType detectListItemType(String trimmedLine) {
        if (Pattern.matches('^[-*]\\s+.+', trimmedLine)) {
            return ListItemType.UNORDERED;
        } else if (Pattern.matches('^\\d+\\.\\s+.+', trimmedLine)) {
            return ListItemType.ORDERED;
        }
        return ListItemType.NONE;
    }

    /**
     * @description Handles an unordered list item.
     * @param trimmedLine The trimmed line containing the list item
     * @param state The current list processing state
     */
    private static void handleUnorderedListItem(String trimmedLine, ListProcessingState state) {
        if (!state.inUnorderedList) {
            state.processedLines.add('<ul>');
            state.inUnorderedList = true;
        }
        if (state.inOrderedList) {
            state.processedLines.add('</ol>');
            state.inOrderedList = false;
        }
        String content = trimmedLine.replaceFirst('^[-*]\\s+', '');
        state.processedLines.add('<li>' + content + '</li>');
    }

    /**
     * @description Handles an ordered list item.
     * @param trimmedLine The trimmed line containing the list item
     * @param state The current list processing state
     */
    private static void handleOrderedListItem(String trimmedLine, ListProcessingState state) {
        if (!state.inOrderedList) {
            state.processedLines.add('<ol>');
            state.inOrderedList = true;
        }
        if (state.inUnorderedList) {
            state.processedLines.add('</ul>');
            state.inUnorderedList = false;
        }
        String content = trimmedLine.replaceFirst('^\\d+\\.\\s+', '');
        state.processedLines.add('<li>' + content + '</li>');
    }

    /**
     * @description Handles a non-list line.
     * @param line The original line (not trimmed)
     * @param state The current list processing state
     */
    private static void handleNonListLine(String line, ListProcessingState state) {
        if (state.inUnorderedList) {
            state.processedLines.add('</ul>');
            state.inUnorderedList = false;
        }
        if (state.inOrderedList) {
            state.processedLines.add('</ol>');
            state.inOrderedList = false;
        }
        state.processedLines.add(line);
    }

    /**
     * @description Closes any open lists at the end of processing.
     * @param state The current list processing state
     */
    private static void closeOpenLists(ListProcessingState state) {
        if (state.inUnorderedList) {
            state.processedLines.add('</ul>');
        }
        if (state.inOrderedList) {
            state.processedLines.add('</ol>');
        }
    }

    /**
     * @description Enum for list item types.
     */
    private enum ListItemType {
        UNORDERED,
        ORDERED,
        NONE
    }

    /**
     * @description State holder for list processing to avoid multiple return values.
     */
    private class ListProcessingState {
        public List<String> processedLines = new List<String>();
        public Boolean inUnorderedList = false;
        public Boolean inOrderedList = false;
    }

    /**
     * @description Converts newlines to HTML paragraph and break tags.
     * @param input The input to convert
     * @return String Input with newlines converted to HTML
     */
    @TestVisible
    private static String convertNewlinesToHtml(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input;

        // Double newlines become paragraph breaks
        result = result.replaceAll('\\n\\n+', '</p><p>');
        // Single newlines become <br>
        result = result.replaceAll('\\n', '<br>');

        return result;
    }

    // ============================================================
    // HTML SANITIZATION & CLEANUP
    // ============================================================

    /**
     * @description Sanitizes HTML to only allow Salesforce-safe tags.
     *              Allowed: <p>, <br>, <strong>, <em>, <ul>, <ol>, <li>
     * @param input The input HTML to sanitize
     * @return String Sanitized HTML with only allowed tags
     */
    @TestVisible
    private static String sanitizeHtmlTags(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input;

        // Temporarily encode allowed tags
        result = result.replaceAll('(?i)<(p|strong|em|ul|ol|li)(\\s[^>]*)?>', '{{SAFE_OPEN_$1}}');
        result = result.replaceAll('(?i)</(p|strong|em|ul|ol|li)>', '{{SAFE_CLOSE_$1}}');
        result = result.replaceAll('(?i)<br\\s*/?>', '{{SAFE_BR}}');

        // Remove ALL remaining HTML tags
        result = result.replaceAll('<[^>]+>', '');

        // Restore allowed tags (without attributes)
        result = result.replaceAll('\\{\\{SAFE_OPEN_(p|strong|em|ul|ol|li)\\}\\}', '<$1>');
        result = result.replaceAll('\\{\\{SAFE_CLOSE_(p|strong|em|ul|ol|li)\\}\\}', '</$1>');
        result = result.replaceAll('\\{\\{SAFE_BR\\}\\}', '<br>');

        return result;
    }

    /**
     * @description Final cleanup and normalization of formatted HTML.
     * @param input The HTML to clean up
     * @return String Cleaned and normalized HTML
     */
    @TestVisible
    private static String cleanupFormatting(String input) {
        if (String.isBlank(input)) {
            return '';
        }

        String result = input;

        // Remove empty tags
        result = result.replaceAll('(?i)<(p|strong|em|li)>\\s*</\\1>', '');
        result = result.replaceAll('(?i)<(p|strong|em|ul|ol|li)\\s*/>', '');

        // Limit consecutive <br> tags
        result = result.replaceAll('(<br>\\s*){3,}', '<br><br>');

        // Clean <br> inside list items
        result = result.replaceAll('(?i)<li>\\s*<br>', '<li>');
        result = result.replaceAll('(?i)<br>\\s*</li>', '</li>');

        // Trim and remove leading/trailing <br>
        result = result.trim();
        result = result.replaceAll('^(<br>\\s*)+', '');
        result = result.replaceAll('(<br>\\s*)+$', '');

        // Wrap in <p> if needed
        if (String.isNotBlank(result) && !Pattern.matches('(?i)^<(p|ul|ol).*', result)) {
            result = '<p>' + result + '</p>';
        }

        // Convert double <br> to paragraph breaks
        result = result.replaceAll('<br>\\s*<br>', '</p><p>');

        // Remove empty paragraphs
        result = result.replaceAll('(?i)<p>\\s*</p>', '');

        // Normalize tag case to lowercase
        result = result.replaceAll('(?i)<(/?)P>', '<$1p>');
        result = result.replaceAll('(?i)<(/?)BR>', '<$1br>');
        result = result.replaceAll('(?i)<(/?)STRONG>', '<$1strong>');
        result = result.replaceAll('(?i)<(/?)EM>', '<$1em>');
        result = result.replaceAll('(?i)<(/?)UL>', '<$1ul>');
        result = result.replaceAll('(?i)<(/?)OL>', '<$1ol>');
        result = result.replaceAll('(?i)<(/?)LI>', '<$1li>');

        return result.trim();
    }

    /**
     * @description Removes empty HTML tags from the input HTML.
     * @param htmlRichText The HTML to clean up
     * @return String Cleaned HTML with empty tags removed
     */
    @TestVisible
    private static String removeEmptyHtmlTags(String htmlRichText) {
        if (String.isBlank(htmlRichText)) {
            return '';
        }

        String cleaned = htmlRichText;

        // Normalize whitespace
        cleaned = cleaned.replaceAll('\\s+', ' ');

        // Iteratively remove empty tags (nested)
        Boolean changed = true;
        while (changed) {
            String beforeText = cleaned;
            cleaned = cleaned.replaceAll('<(p|ul|ol|li|strong|em|span)>(\\s|&nbsp;|<br\\s*/?>)*</\\1>', '');
            changed = !cleaned.equals(beforeText);
        }

        // Remove <br> between blocks
        cleaned = cleaned.replaceAll('(</(p|ul|ol|li)>)\\s*<br\\s*/?>\\s*(<(p|ul|ol|li)>)', '$1$3');

        // Collapse multiple <br> into one
        cleaned = cleaned.replaceAll('(<br\\s*/?>\\s*){2,}', '<br>');

        // Merge consecutive <ul> blocks
        cleaned = cleaned.replaceAll('</ul>\\s*<ul>', '');

        // Final cleanup of empty lists
        Boolean listChanged = true;
        while (listChanged) {
            String beforeList = cleaned;
            cleaned = cleaned.replaceAll('<(ul|ol)>(\\s|&nbsp;|<br\\s*/?>)*</\\1>', '');
            listChanged = !cleaned.equals(beforeList);
        }

        return cleaned.trim();
    }
}
