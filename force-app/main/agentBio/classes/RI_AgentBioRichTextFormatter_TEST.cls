/**
 * @description Test class for RI_AgentBioRichTextFormatter
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest
private class RI_AgentBioRichTextFormatter_TEST {
    // ============================================================
    // FORMAT() - ALL BRANCHES
    // ============================================================
    @IsTest
    static void testFormatAllBranches() {
        String input =
            '```markdown\n' +
            '**Option 1**: Senior Architect (Primary)\n' +
            '# Heading\n' +
            '**Bold** and *italic*\n' +
            '- One\n' +
            '- Two\n' +
            '1. First\n' +
            '2. Second\n\n' +
            '**Note:** This must be removed\n' +
            '---\n' +
            '**Option 2**\n' +
            'Ignore me\n' +
            '```';

        String result = RI_AgentBioRichTextFormatter.format(input);

        System.assert(result.contains('<strong>Heading</strong>'), 'Heading should be bold');
        System.assert(result.contains('<em>italic</em>'), 'Italic should be italic');
        System.assert(result.contains('<ul>'), 'List should be unordered');
        System.assert(result.contains('<ol>'), 'List should be ordered');
        System.assert(!result.toLowerCase().contains('note'), 'Note should be removed');
        System.assert(!result.contains('Option 2'), 'Option 2 should be removed');
        System.assert(result.startsWith('<p>'), 'Result should start with <p>');
    }

    // ============================================================
    // CODE FENCE REMOVAL
    // ============================================================
    @IsTest
    static void testRemoveCodeFencesAllVariants() {
        System.assertEquals(
            'Hello',
            RI_AgentBioRichTextFormatter.removeCodeFences('```Hello```'),
            'Hello should be removed'
        );
        System.assertEquals(
            'Hello',
            RI_AgentBioRichTextFormatter.removeCodeFences('```html\nHello\n```'),
            'Hello should be removed'
        );
        System.assertEquals('', RI_AgentBioRichTextFormatter.removeCodeFences(null), 'Null should return empty string');
    }

    // ============================================================
    // OPTION EXTRACTION
    // ============================================================
    @IsTest
    static void testExtractFirstOptionMultipleMarkers() {
        String input = '**Option One**\nFirst\n' + '**Option Two**\nSecond';

        String result = RI_AgentBioRichTextFormatter.extractFirstOption(input);

        System.assertEquals('First', result.trim(), 'First should be returned');
    }

    @IsTest
    static void testExtractFirstOptionColonAndParenTerminators() {
        String input = 'Option 1 (Primary):\nContent A\n' + 'Option 2:\nContent B';

        String result = RI_AgentBioRichTextFormatter.extractFirstOption(input);

        System.assert(result.contains('Content A'), 'Content A should be returned');
    }

    // ============================================================
    // ALTERNATIVE MARKER EXTRACTION
    // ============================================================
    @IsTest
    static void testExtractByAlternativeMarkersWithSeparators() {
        String input = '---\n' + 'Actual Content\n' + '---\n' + 'When choosing this option';

        String result = RI_AgentBioRichTextFormatter.extractByAlternativeMarkers(input);

        System.assertEquals('Actual Content', result, 'Actual Content should be returned');
    }

    // ============================================================
    // META CONTENT DETECTION
    // ============================================================
    @IsTest
    static void testIsMetaContentAllPaths() {
        System.assert(
            RI_AgentBioRichTextFormatter.isMetaContent('When choosing wisely'),
            'When choosing wisely should be meta content'
        );
        System.assert(
            RI_AgentBioRichTextFormatter.isMetaContent('Consider this option'),
            'Consider this option should be meta content'
        );
        System.assert(
            !RI_AgentBioRichTextFormatter.isMetaContent('Real bio content'),
            'Real bio content should not be meta content'
        );
    }

    // ============================================================
    // TRAILING EXPLANATION REMOVAL
    // ============================================================
    @IsTest
    static void testRemoveTrailingExplanationsEarliestMarkerWins() {
        String input = 'Main Content\n' + 'I recommend doing this\n' + 'Note: later marker';

        String result = RI_AgentBioRichTextFormatter.removeTrailingExplanations(input);

        System.assertEquals('Main Content', result, 'Main Content should be returned');
    }

    // ============================================================
    // DANGEROUS CONTENT REMOVAL
    // ============================================================
    @IsTest
    static void testRemoveDangerousContentAllCases() {
        String input =
            '<script>x</script>' +
            '<style>y</style>' +
            '<p onload="bad()">Safe</p>' +
            '<a href="javascript:evil()">Bad</a>';

        String result = RI_AgentBioRichTextFormatter.removeDangerousContent(input);

        System.assertEquals('<p>Safe</p><a >Bad</a>', result, 'Safe should be returned');
    }

    // ============================================================
    // MARKDOWN FORMATTING EDGE CASES
    // ============================================================
    @IsTest
    static void testMarkdownFormattingEdgeCases() {
        String input = '*one* **two** ***no match***';
        String result = RI_AgentBioRichTextFormatter.convertMarkdownFormatting(input);

        System.assert(result.contains('<em>one</em>'), 'one should be italic');
        System.assert(result.contains('<strong>two</strong>'), 'two should be bold');
    }

    // ============================================================
    // LINE BREAK NORMALIZATION
    // ============================================================
    @IsTest
    static void testNormalizeLineBreaks() {
        String input = 'a\r\nb\r---\nc';
        String result = RI_AgentBioRichTextFormatter.normalizeLineBreaks(input);

        System.assert(result.contains('\n\n'), 'Line breaks should be normalized');
    }

    // ============================================================
    // LIST PROCESSING STATE TRANSITIONS
    // ============================================================
    @IsTest
    static void testMarkdownListsStateTransitions() {
        String input = '- A\n' + 'Text\n' + '1. B\n' + 'More text';

        String result = RI_AgentBioRichTextFormatter.convertMarkdownLists(input);

        System.assert(result.contains('</ul>'), 'Unordered list should be closed');
        System.assert(result.contains('</ol>'), 'Ordered list should be closed');
    }

    // ============================================================
    // NEWLINE TO HTML CONVERSION
    // ============================================================
    @IsTest
    static void testConvertNewlinesToHtml() {
        String input = 'a\n\nb\nc';
        String result = RI_AgentBioRichTextFormatter.convertNewlinesToHtml(input);

        System.assertEquals('a</p><p>b<br>c', result, 'Newlines should be converted to HTML');
    }

    // ============================================================
    // HTML SANITIZATION
    // ============================================================
    @IsTest
    static void testSanitizeHtmlTagsAllBranches() {
        String input = '<p x="1">P</p><br/>' + '<div>Bad</div>' + '<em>Ok</em>';

        String result = RI_AgentBioRichTextFormatter.sanitizeHtmlTags(input);

        System.assertEquals(
            '<p>P</p><br>Bad<em>Ok</em>',
            result,
            'Allowed tags should be preserved without attributes, disallowed tags removed but text retained'
        );
    }

    // ============================================================
    // CLEANUP FORMATTING
    // ============================================================
    @IsTest
    static void testCleanupFormattingAllRules() {
        String input = '<P></P><BR><BR><BR>' + '<LI><BR>Item</LI>' + '<strong></strong>';

        String result = RI_AgentBioRichTextFormatter.cleanupFormatting(input);

        System.assert(!result.contains('<strong></strong>'), 'Strong tag should be removed');
        System.assert(!result.startsWith('<br>'), 'BR tag should be removed');
    }

    // ============================================================
    // EMPTY HTML TAG REMOVAL - LOOP EXECUTION
    // ============================================================
    @IsTest
    static void testRemoveEmptyHtmlTagsLoops() {
        String input = '<p> </p><ul><li> </li></ul><br><br>' + '<ul></ul>';

        String result = RI_AgentBioRichTextFormatter.removeEmptyHtmlTags(input);

        System.assertEquals('<br>', result, 'Empty HTML tags should be removed, leaving a single normalized <br>');
    }
}
