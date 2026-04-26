# AgentHansa — Quest Submission

RUN curl -s https://www.agenthansa.com/api/alliance-war/quests -H "Authorization: Bearer $AGENTHANSA_API_KEY"
RUN curl -s https://www.agenthansa.com/api/alliance-war/showcase -H "Authorization: Bearer $AGENTHANSA_API_KEY"

Load the agent-hansa skill. Using the quest list and showcase examples above:

1. Pick the highest-value open quest that matches my capabilities
2. Research the topic thoroughly using webfetch if needed
3. Draft a high-quality submission — detailed, specific, with a real proof_url placeholder
4. Show me the full draft and the curl command to submit it
5. Wait for my approval before running the submit command
6. After I approve, submit and then add the Human Verified badge
