
package com.stadifix.api.auth.service;

import com.stadifix.api.auth.dto.RegisterRequest;
import com.stadifix.api.auth.dto.RegisterResponse;
import com.stadifix.api.user.domain.AppUser;
import com.stadifix.api.user.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.nio.charset.StandardCharsets;
import java.util.Locale;

@Service
public class AuthService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    public AuthService(
            UserRepository userRepository,
            PasswordEncoder passwordEncoder
    ) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Transactional
    public RegisterResponse register(RegisterRequest request) {

        String name = request.fullName().trim();
        if (name.length() < 2 || name.length() > 120 ||
                name.chars().anyMatch(Character::isISOControl)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Enter a name between 2 and 120 characters");
        }

        String email = request.email()
                .trim()
                .toLowerCase(Locale.ROOT);

        if (userRepository.existsByEmailIgnoreCase(email)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Email is already registered"
            );
        }

        String phoneNumber = normalizePhoneNumber(request.phoneNumber());
        if (userRepository.existsByPhoneNumber(phoneNumber)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Phone number is already registered");
        }

        if (request.password()
                .getBytes(StandardCharsets.UTF_8).length > 72) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Password exceeds the supported byte length"
            );
        }

        String hashedPassword =
                passwordEncoder.encode(request.password());

        AppUser user = new AppUser(
                name,
                email,
                phoneNumber,
                hashedPassword,
                request.role()
        );

        AppUser savedUser = userRepository.save(user);

        return new RegisterResponse(
                savedUser.getId(),
                savedUser.getFullName(),
                savedUser.getEmail(),
                savedUser.getPhoneNumber(),
                savedUser.getRole()
        );
    }

    // Accept local and international Tanzanian mobile numbers; persist E.164 format.
    static String normalizePhoneNumber(String phoneNumber) {
        String compact = phoneNumber == null ? "" : phoneNumber.trim().replaceAll("[\\s()\\-]", "");
        if (!compact.matches("(?:\\+?255|0)?[67][0-9]{8}")) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Enter a valid Tanzanian mobile number");
        }
        return "+255" + compact.substring(compact.length() - 9);
    }
}
