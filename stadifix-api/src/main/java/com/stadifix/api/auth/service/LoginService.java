
package com.stadifix.api.auth.service;

import com.stadifix.api.auth.dto.LoginRequest;
import com.stadifix.api.auth.dto.LoginResponse;
import com.stadifix.api.user.domain.AppUser;
import com.stadifix.api.user.repository.UserRepository;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.*;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Locale;
import java.util.Optional;

@Service
public class LoginService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtEncoder jwtEncoder;
    private final LoginAttemptLimiter attemptLimiter;
    private final String dummyPasswordHash;
    private final long expirationMinutes;
    private final String issuer;

    public LoginService(
            UserRepository userRepository,
            PasswordEncoder passwordEncoder,
            JwtEncoder jwtEncoder,
            LoginAttemptLimiter attemptLimiter,
            @Value("${stadifix.jwt.access-token-minutes}")
            long expirationMinutes,
            @Value("${stadifix.jwt.issuer}") String issuer
    ) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtEncoder = jwtEncoder;
        this.attemptLimiter = attemptLimiter;
        this.dummyPasswordHash = passwordEncoder.encode(java.util.UUID.randomUUID().toString());
        this.expirationMinutes = expirationMinutes;
        this.issuer = issuer;
    }

    public LoginResponse login(LoginRequest request) {

        String email = request.email()
                .trim()
                .toLowerCase(Locale.ROOT);

        AppUser user = attemptLimiter.authenticate(email, () -> {
            if (request.password().getBytes(StandardCharsets.UTF_8).length > 72) {
                return Optional.empty();
            }
            Optional<AppUser> candidate = userRepository.findByEmailIgnoreCase(email);
            // Verify an equivalent hash for unknown accounts to avoid an obvious timing difference.
            String hash = candidate.map(AppUser::getPasswordHash).orElse(dummyPasswordHash);
            return passwordEncoder.matches(request.password(), hash) ? candidate : Optional.empty();
        }).orElseThrow(this::invalidCredentials);

        Instant now = Instant.now();

        Instant expiry = now.plus(
                expirationMinutes,
                ChronoUnit.MINUTES
        );

        JwtClaimsSet claims = JwtClaimsSet.builder()
                .issuer(issuer)
                .issuedAt(now)
                .expiresAt(expiry)
                .subject(user.getId().toString())
                .build();

        JwsHeader header = JwsHeader
                .with(MacAlgorithm.HS256)
                .build();

        String token = jwtEncoder.encode(
                JwtEncoderParameters.from(header, claims)
        ).getTokenValue();

        return new LoginResponse(
                token,
                "Bearer",
                expirationMinutes * 60
        );
    }

    private ResponseStatusException invalidCredentials() {
        return new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Invalid email or password"
        );
    }
}
