def promoted: [
  "features.store_url",
  "metrics.collectors",
  "metrics.enable",
  "metrics.port",
  "secrets.master_key",
  "server.port",
  "server.proxy_domain",
  "server.root"
];

def groups:
  [
    .properties | to_entries[]
    | (.key | ltrimstr("WS_") | ascii_downcase) as $name
    | ($name | index("_")) as $split
    | {group: $name[:$split], key: $name[$split + 1:], env: .key, prop: .value}
    | select(("\(.group).\(.key)" | IN(promoted[])) | not)
  ]
  | reduce .[] as $entry ({}; .[$entry.group] += [$entry]);

def config_values:
  "  # config:\n" + (
    groups | to_entries | map(
      "    # \(.key):\n" + (
        .value | map(
          "      # -- \(.prop.description)\n      # Maps to: \(.env)\n      # \(.key):"
          + (if .prop["x-delimiter"] then " []" else "" end)
        ) | join("\n\n")
      )
    ) | join("\n\n")
  );

def config_schema:
  {
    type: "object",
    properties: (groups | map_values({
      type: "object",
      properties: (map({
        key: .key,
        value: {
          description: .prop.description,
          oneOf: (
            [
              {type: .prop.type},
              {
                type: "object",
                properties: {valueFrom: {type: "object"}},
                required: ["valueFrom"],
                additionalProperties: false
              },
              {type: "null"}
            ]
            + (if .prop["x-delimiter"] then [{type: "array", items: {type: "string"}}] else [] end)
          )
        }
      }) | from_entries),
      additionalProperties: false
    })),
    additionalProperties: false
  };
