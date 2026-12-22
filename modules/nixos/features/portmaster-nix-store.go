package tags

import (
	"regexp"

	"github.com/safing/portmaster/service/process"
	"github.com/safing/portmaster/service/profile"
)

func init() {
	err := process.RegisterTagHandler(new(NixStoreHandler))
	if err != nil {
		panic(err)
	}
}

var nixStorePathRegex = regexp.MustCompile(`^/nix/store/[0-9a-z]{32}-([^/]+)(/.*)?$`)

// NixStoreHandler gives Nix store binaries a matching path without the store
// hash and package version, so updates keep using the same profile.
type NixStoreHandler struct{}

// Name returns the tag handler name.
func (h *NixStoreHandler) Name() string {
	return "NixStore"
}

// TagDescriptions returns a list of all possible tags and their description
// of this handler.
func (h *NixStoreHandler) TagDescriptions() []process.TagDescription {
	return nil
}

// AddTags sets a version independent matching path for Nix store binaries.
func (h *NixStoreHandler) AddTags(p *process.Process) {
	path := p.MatchingPath
	if path == "" {
		path = p.Path
	}
	if stable, ok := nixStableMatchingPath(path); ok {
		p.MatchingPath = stable
	}
}

// CreateProfile returns nil, the default profile is created from MatchingPath.
func (h *NixStoreHandler) CreateProfile(_ *process.Process) *profile.Profile {
	return nil
}

func nixStableMatchingPath(path string) (string, bool) {
	m := nixStorePathRegex.FindStringSubmatch(path)
	if m == nil {
		return "", false
	}
	return "/nix/store/*-" + nixPackageName(m[1]) + m[2], true
}

// nixPackageName follows builtins.parseDrvName: the version starts at the
// first dash that is not followed by a letter.
func nixPackageName(storeName string) string {
	for i := 0; i+1 < len(storeName); i++ {
		c := storeName[i+1]
		if storeName[i] == '-' && !(c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z') {
			return storeName[:i]
		}
	}
	return storeName
}
