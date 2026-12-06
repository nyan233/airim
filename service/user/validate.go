package user

import (
	"fmt"
	"strings"
	"unicode"
	"unicode/utf8"
)

const (
	minPasswordBytes  = 8
	maxPasswordBytes  = 72 // bcrypt ignores bytes beyond 72; reject them explicitly.
	maxNameRunes      = 32
	maxSignatureRunes = 200
	maxMoodRunes      = 32
)

func normalizeAccount(raw string) (string, error) {
	account := strings.ToLower(strings.TrimSpace(raw))
	if len(account) < 3 || len(account) > 32 {
		return "", fmt.Errorf("%w: account must be 3-32 characters", ErrInvalidArgument)
	}
	for _, r := range account {
		if !(r == '_' || unicode.IsDigit(r) || (r >= 'a' && r <= 'z')) {
			return "", fmt.Errorf("%w: account may contain only letters, digits and underscore", ErrInvalidArgument)
		}
	}
	return account, nil
}

func validatePassword(password string) error {
	if len(password) < minPasswordBytes || len(password) > maxPasswordBytes {
		return fmt.Errorf("%w: password must be %d-%d bytes", ErrInvalidArgument, minPasswordBytes, maxPasswordBytes)
	}
	return nil
}

// normalizeName validates a display name. An empty raw name uses fallback when
// fallback is non-empty; otherwise it is rejected.
func normalizeName(raw, fallback string) (string, error) {
	if name := strings.TrimSpace(raw); name != "" {
		return checkName(name)
	}
	if fallback == "" {
		return "", fmt.Errorf("%w: name must not be empty", ErrInvalidArgument)
	}
	return fallback, nil
}

func checkName(name string) (string, error) {
	name = strings.TrimSpace(name)
	count := utf8.RuneCountInString(name)
	if count == 0 || count > maxNameRunes {
		return "", fmt.Errorf("%w: name must be 1-%d characters", ErrInvalidArgument, maxNameRunes)
	}
	for _, r := range name {
		if unicode.IsControl(r) {
			return "", fmt.Errorf("%w: name must not contain control characters", ErrInvalidArgument)
		}
	}
	return name, nil
}

func normalizeSignature(raw string) (string, error) {
	signature := strings.TrimSpace(raw)
	if utf8.RuneCountInString(signature) > maxSignatureRunes {
		return "", fmt.Errorf("%w: signature must be at most %d characters", ErrInvalidArgument, maxSignatureRunes)
	}
	return signature, nil
}

func normalizeMood(raw string) (string, error) {
	mood := strings.TrimSpace(raw)
	if utf8.RuneCountInString(mood) > maxMoodRunes {
		return "", fmt.Errorf("%w: mood must be at most %d characters", ErrInvalidArgument, maxMoodRunes)
	}
	return mood, nil
}

func normalizeGender(raw string) (string, error) {
	switch gender := strings.ToLower(strings.TrimSpace(raw)); gender {
	case "", "male", "female", "other":
		return gender, nil
	default:
		return "", fmt.Errorf("%w: gender must be male, female, other or empty", ErrInvalidArgument)
	}
}

func isDuplicateError(err error) bool {
	if err == nil {
		return false
	}
	message := strings.ToLower(err.Error())
	return strings.Contains(message, "unique") || strings.Contains(message, "constraint") ||
		strings.Contains(message, "conflict")
}

var errInvalidCredentials = fmt.Errorf("%w: invalid account or password", ErrUnauthenticated)
