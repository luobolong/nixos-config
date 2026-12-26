function main(config, profileName) {
  // Use the same keywords for routing, system DNS and fake-IP exclusions.
  const payload = ["DOMAIN-KEYWORD,allhistory", "DOMAIN-KEYWORD,wanmei"];
  const direct = payload.map(rule => rule + ",DIRECT");
  const managed = new Set(direct.map(rule => rule.toLowerCase()));

  // Verge applies the subscription's prepend rules before this global script.
  config.rules = [
    ...direct,
    ...(config.rules || []).filter(rule => !managed.has(rule.toLowerCase())),
  ];

  const name = "work-system-dns";
  const key = "rule-set:" + name;
  config["rule-providers"] = config["rule-providers"] || {};
  config["rule-providers"][name] = { type: "inline", behavior: "classical", payload };

  const dns = config.dns || (config.dns = {});
  dns["nameserver-policy"] = {
    [key]: ["system"],
    ...dns["nameserver-policy"],
  };
  const filters = dns["fake-ip-filter"] || (dns["fake-ip-filter"] = []);
  if (!filters.includes(key)) filters.push(key);
  return config;
}
